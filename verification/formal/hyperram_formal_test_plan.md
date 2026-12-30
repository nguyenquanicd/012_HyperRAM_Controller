# Formal test plan: HyperRAM controller

Status: approved on 2026-12-28 for writing and loading the property code. The code is written and all 14 configurations load.
The first proof run was approved on 2026-12-28 and the corrections after it on 2026-12-29 and 2026-12-30 (Section 12).

Terms: Clock Domain Crossing (CDC); Bounded Model Checking (BMC), which searches for a failure up to a fixed number of
clock cycles; Property Directed Reachability (PDR), which can prove a property for any length of time; k-induction, a
second unbounded method; Output Enable (OE); Command and Address phase (CA); CK, the HyperBus clock; tick, the end of one
CK period inside the controller. A *cover* shows that the situation a property talks about can really occur.

## 1. Summary

| Item | Value |
|---|---|
| Design | `m_vlsit_hyperram_controller`, commit `cebc6f9`; the first run used `0897ed3` |
| Specification | `spec/HyperRAM_Controller_Design_Specification.md`, version 0.8 (0.7 with DEC-071 and DEC-072) |
| Tool | OSS CAD Suite: SBY 0.72, Yosys 0.72 with the slang reader, ABC PDR, Bitwuzla 0.9.1, Yices 2.8.0 |
| Properties | 23 planned properties in 4 groups, written as 56 assertions and 30 covers, with 9 environment assumptions |
| Order | Group A (CS# and pins), B (AXI), C (clock crossings), then D (start-up and idle) |

What a full pass proves: the CS# timing rules, the pin ownership, the AXI handshake rules, the limits on outstanding
requests and the pointer rules of the read-capture crossing hold for every input sequence that the assumptions allow, in
the listed configurations.

What it does not prove: data correctness from AXI to the RAM and back, performance, liveness (that every request ends),
metastability, analog timing at the pins, and behavior with other parameter values.

## 2. Specification facts

### 2.1 Interfaces and ports

Port lists are in specification Sections 6.2 to 6.4. The properties use these interfaces: the five AXI4 channels, the
HyperBus pins (`o_hb_cs_n`, `o_clk_hb`, `o_clk_hb_n`, `o_hb_dq_oe`, `o_hb_rwds_oe`, `o_rst_n_mem`), `o_idle`,
`i_mem_pwr_good`, and the segment interface between the AXI frontend and the HyperBus controller.

### 2.2 Clocks, resets, parameters

| Item | Fact | Locator |
|---|---|---|
| `i_clk_core` | Clock of the AXI frontend, the HyperBus controller and the PHY | REQ-CLK-001 |
| `i_clk_cap` | Capture clock from the delayed RWDS; crosses only through the capture ring | REQ-CLK-002, CDC-003 |
| `i_clk_axi` | Same as the core clock (`PARA_AXI_CLK_ASYNC` = 0) or unrelated to it (1) | REQ-CLK-003 |
| `i_rst_n_core` | Active-low, asserted asynchronously, released synchronously, only after `o_idle` = 1 | REQ-RST-003 |
| Timing fields | Counts of CK periods; must not change while `hr_ctrl.en` = 1 | REQ-CSR-002, REQ-CSR-006 |
| Legal ranges | `init_lat` 3 to 8; `t_csm` from max(`t_css`, 1) + 5 + 2 x `init_lat` to 800; `t_cshi` at least 1; `ck_div` even, at least 2 | REQ-MEM-005 |

### 2.3 Requirements

The specification asks for formal checks in Sections 15.3 and 15.4 (SVA-001 to SVA-006). The property plan in Section 7
covers these six and adds properties for the requirements named there.

### 2.4 Stated limitations

| Excluded item | Locator |
|---|---|
| FIXED bursts are not supported; only the error answer is checked | REQ-IF-002 |
| Changing a timing field while the controller is enabled has no defined effect | REQ-CSR-006 |
| Exclusive access and the omitted AXI sideband signals | REQ-IF-001 |
| Work in flight when power-good falls is not guaranteed to complete | REQ-PWR-001 |

## 3. Specification review

Findings that affect a property. They come from reading the specification and the RTL, not from a tool.

| ID | Severity | Finding | Why it matters | Interim handling |
|---|---|---|---|---|
| FR-01 | Major | With `PARA_AXI_CLK_ASYNC` = 1 the AXI ready pins do not wait for the start-up. The port table and SVA-006 say AWREADY, WREADY and ARREADY are LOW until `hr_sts.init_done`. In the RTL they come from the bridge, where ready means only "the FIFO is not full" (`003_AsyncAXI4Bridge`, `m_vlsit_axi_async_ar.sv:100`, `m_vlsit_axi_async_aw.sv:100`) | SVA-006 at the pins would fail in this configuration | Closed: the specification was corrected (DEC-069). F-D1 checks the frontend, and the pins in the synchronous setting |
| FR-02 | Major | With `PARA_AXI_CLK_ASYNC` = 1 the IP can accept more than four requests per direction at the pins: four in the bridge and four in the frontend. The bridge also stores finished responses, up to four B and 16 R beats. REQ-IF-002 allowed four | The limit would fail at the pins in this configuration | Closed: the specification was corrected (DEC-069). F-B4 checks the frontend |
| FR-03 | Minor | SVA-005 says an OE is never HIGH "while the device drives the lane" but does not say in which periods the device drives | The property needs exact periods | The rules in F-A4 are used: no DQ OE in a read after the CA phase; no RWDS OE outside the write data phase (port table of `o_hb_rwds_oe`) |
| FR-04 | Minor | The specification does not say whether the CS# limits also hold when a timeout or a power-good loss ends a transaction early | It decides whether an abort is an exception | No exception: the limits are checked in every case except core reset |
| FR-05 | Minor | The header of `m_vlsit_hyperbus_ctrl.sv` says that an unlisted wrapped segment is not split by `t_csm`, while REQ-IF-003 and REQ-MEM-003 require the split | A reader could exclude wrapped bursts from the limit | The specification wins: F-A1 covers wrapped bursts; the comment is a candidate for a later text correction |
| FR-06 | Major | A write leaves its queue entry when its B response is loaded into the output register, not when the manager takes it (`m_vlsit_axi4_frontend.sv`, `w_wq_free`). While that B waits, a fifth write can be accepted and `hr_sts.wr_out` is one too low. REQ-IF-002 allows four writes, and Section 5.3 lets the counter decrease when the B is accepted | F-B4 for writes is expected to fail | Confirmed by the first run; the RTL was corrected (BUG-031) |
| FR-07 | Minor | A FIXED burst close to the end of the aperture gets DECERR instead of SLVERR, because the RTL computes its range like an INCR burst (`f_hi33`). In AXI every beat of a FIXED burst uses the same address | F-B7 is expected to fail for this case | Confirmed by the first run; the RTL was corrected (BUG-032, DEC-072) |
| FR-08 | Minor | The overrun flag of the capture ring compares 3-bit pointers. Exactly eight unread entries look like an empty ring | F-C4 cannot hold for eight entries | F-C4 covers five to seven. The flag passes these values first when each capture clock period is longer than one core clock period |
| FR-09 | Minor | When power-good falls, RESET# falls at once, but CS# rises only at the end of a CK period. The specification gives no limit for this time | The property needs a limit | F-D2 allows three CK periods |
| FR-10 | Minor | The specification describes RWDS OE as active in the write data phase only. The RTL also drives RWDS LOW in the last latency period, which the HyperBus standard requires (mask preamble, 001-99253 Rev. H) | F-A4 as first written would fail for correct behavior | F-A4 allows this one period |
| FR-11 | Minor | A split read ends one and a split write two CK periods before `t_csm`. The specification did not say this | The situation C-A1 as first written cannot be reached | Closed: the specification was extended (DEC-071). C-A1 waits for `t_csm` - 1 periods of a memory transfer after start-up (BUG-033, BUG-036) |

No finding is a Blocker, because each has an interim handling. FR-06 to FR-10 were found while the properties were written.
FR-06 and FR-07 came from reading the code and were confirmed by the first run. FR-11 was found by that run.

## 4. Standards and compliance matrix

| Standard | Revision | Claim | Document | Clause | Property | Plan |
|---|---|---|---|---|---|---|
| AMBA AXI4 | Arm IHI 0022 Issue H.c, Part A | REQ-IF-001 | Local conversion, REF-011 | A3.2.1, A3.2.2: VALID stays asserted and the payload stays stable until the handshake | F-B1 | Verify |
| AMBA AXI4 | same | same | same | A3.3: a response follows its request; B follows the last W beat | F-B2, F-B3 | Verify |
| AMBA AXI4 | same | same | same | A3.4: beat count and RLAST; burst rules of the request | F-B2, AM-1 | Verify on R; assume on AW, W, AR |
| AMBA AXI4 | same | same | same | A5: same-ID responses in request order | F-B5 | Verify |
| HyperBus | Infineon 001-99253 Rev. H | REF-001 | Local conversion | CS# high time, CS# low time, read-write recovery | F-A1, F-A2 | Verify through the programmed counts |
| AMBA APB4 | Arm IHI 0024 Issue D, APB4 profile | REQ-CSR-001 | Local conversion, REF-010 | All | None | Not in this campaign: Section 7.5 |

## 5. Formal configuration

| Config | Module under check | Parameter and field values | Start state | Why this size | Not checked in this size |
|---|---|---|---|---|---|
| CTRL-X8 | `m_vlsit_hyperbus_ctrl` with `m_vlsit_hyperbus_phy` | x8, two chip selects; `ck_div` 2; all timing fields free within the legal range, constant after enable | Core reset for 2 cycles | Two chip selects are needed for the exclusion rule; free fields cover every legal timing | Other `ck_div` values |
| CTRL-X8-DIV4, -PWR, -CFG | Same | As CTRL-X8 with `ck_div` 4; with free power-good; with fields that may change while the controller is stopped | Same | One variation each | As CTRL-X8 |
| CTRL-X8-S, -S-PWR, -S-CFG, CTRL-X16-S | Same | As CTRL-X8, with small fields: `t_rp`, `t_rh`, `t_rph`, `t_vcs` = 1, `t_csm` at its lower limit to 40 | Same | Used for covers and for BMC when the unbounded proof does not finish | Long counts |
| CTRL-X16 | Same | x16, otherwise as CTRL-X8 | Same | Second memory width | As CTRL-X8 |
| FE-32 | `m_vlsit_axi4_frontend` | AXI 32 bits, x8, buffers 64 bytes, page 128 bytes, capacity 1024 bytes, two chip selects | Same | Smallest legal buffers, page and capacity reach the full and split cases early | Larger buffers and the default page |
| FE-64 | Same | AXI 64 bits, x16, otherwise as FE-32 | Same | Second width pair | As FE-32 |
| RING | `m_vlsit_cap_ring` | 16-bit entries, free and unrelated clocks | Core reset, capture clock quiet | Full depth of the module | 32-bit entries (same pointer logic) |
| BUSY | `m_vlsit_axi4_cdc`, `PARA_AXI_CLK_ASYNC` = 1 | The outputs of the library bridge are free | AXI reset for 2 cycles | The busy logic uses the AXI clock only | The bridge itself |
| TOP-SYNC | `m_vlsit_hyperram_controller` | Default configuration, `PARA_AXI_CLK_ASYNC` = 0, all clocks modelled | All resets for 2 cycles | Only the short start-up checks | Long sequences |

**Reference models.** They are driven only by ports.

| Model | What it remembers | Locator |
|---|---|---|
| CS# counters, one per chip select | CK periods since CS# fell and since it rose | REQ-MEM-003, REQ-MEM-004 |
| CA observer | Period number inside the transaction, read or write bit, register-space bit | REQ-MEM-006, REQ-MEM-011 |
| Request queues, four entries per direction | ID, length and error class of accepted requests; beats already seen | REQ-IF-002, REQ-FUNC-003 |
| Ring write count | Number of writes on the capture clock and one tagged entry | CDC-003 |

**Tool profile.** The rule set of this repository's formal skill is written for the Q3AFORMAL tool, which is not installed
here. This plan uses the installed OSS CAD Suite instead. A trial on small designs written for the test, not on this RTL,
gave these results:

| Trial | Result | Consequence |
|---|---|---|
| Assertion and cover as simple statements in a clocked block, read by slang | PDR and k-induction prove, cover reached | This style is used |
| `assert property` with `disable iff` read by slang | Rejected as unsupported | Not used; earlier cycles are kept in reference registers |
| Two unrelated clocks, everything read by slang | Wrong failure of a correct property | Not used |
| Two unrelated clocks, property wrapper read by the Yosys reader, RTL read by slang | Correct property proven, a deliberately wrong one fails, cover reached | Used for group C and TOP-SYNC |

**Loaded project.** `run_formal.py load` built all 14 configurations on 2026-12-28 from `rtl/filelist.f` without changes and with the
macro `VLSIT_SYNTHESIS` (library cells instead of the simulation model). Every configuration contains all its properties and has no
undriven signal. Differences from the plain RTL:

- In the CTRL configurations the outputs of the capture ring are free inputs. This includes every behavior of the real ring.
- In BUSY the outputs of the library bridge are free inputs, limited by AM-8.
- RING and TOP-SYNC read four internal signals (`reg_wgray`, `reg_rbin`, `w_wbin_s`, `w_init_done`) that are not ports.
- In the single-clock configurations the falling-edge flop of the CK output moves half a core clock later than in the RTL. It stays
  inside the same CK period, so F-A5 is checked at the resolution of one core clock.

## 6. Environment assumptions

Only inputs are constrained.

| ID | Assumption | Source | Why it is legal | Used in | Guaranteed by |
|---|---|---|---|---|---|
| AM-1 | The AXI manager keeps VALID and the payload stable, sends legal bursts (length, size, no 4 KB crossing, legal WRAP) and sets WLAST on the last beat | IHI 0022 A3.2, A3.4 | Rule of the standard for the manager | B, D | Outside the IP |
| AM-2 | Timing and mode fields are constant while the controller is enabled | REQ-CSR-006 | Changing them is outside the supported sequence | A, D | Software |
| AM-3 | A segment offered to the controller stays stable until taken and has at least one unit | Specification Section 10.4 | Interface inside the IP | A | Assertion F-B6 on the frontend |
| AM-4 | The controller takes only offered segments, pops only the units of a taken write segment and returns exactly the units of a taken read segment, except on an abort | Specification Section 10.4, DEC-044 | Interface inside the IP | B | Assertion F-A6 on the controller |
| AM-5 | Core reset is LOW at the start and then stays HIGH | REQ-RST-003 | Later resets restart the same state | All | SoC reset controller |
| AM-6 | The capture clock does not run while the core reset is released | CDC-003, DEC-040 | Stated condition of the crossing | C | Device idle at reset; checked in simulation |
| AM-7 | `i_mem_pwr_good` is free in group D; it stays HIGH in groups A and B in the first run and is free in a second run | REQ-PWR-001 | The second run removes the assumption | A, B | SoC power supervisor |
| AM-8 | A response leaves the bridge only for a complete accepted request; at most 32 requests per direction are open | F-B2, F-B3; bridge depths (24 reads, 13 writes at most) | The bridge keeps the order and stores a limited number | C (BUSY) | Assertions F-B2, F-B3; library IP 003 |
| AM-9 | A capture clock period is not shorter than a core clock period | Section 7.3, `ck_div` of at least 2 | The capture clock runs at the CK rate, which is at most half of the core clock rate | C (RING) | Clock divider of the IP; the device returns RWDS at the CK rate |

The device answers (RWDS, DQ, capture data and its arrival time) are **not** constrained, as Section 15.4 asks. A very late,
early or missing answer is therefore part of the check.

AM-3 and AM-4 each depend on an assertion of the other side. A result that uses one of them counts only when that
assertion has passed too.

## 7. Property plan

"Unbounded" means PDR or k-induction. The fallback depth applies when the unbounded proof does not finish.

### 7.1 Group A: CS# timing and pins (first priority)

| Plan ID | Requirement | Behavior | Config | Goal | Fallback depth and reason |
|---|---|---|---|---|---|
| F-A1 | REQ-MEM-003, SVA-003 | A CS# is LOW for at most `t_csm` CK periods, for reads, writes, wrapped and merged bursts, register commands and aborted transactions | CTRL-X8, X16 | Unbounded | 260 cycles: start-up about 100, then two transactions of 40 CK at 2 cycles per CK |
| F-A2 | REQ-MEM-004, SVA-004 | Between two transactions of one chip select, CS# is HIGH for at least max(`t_cshi`, `t_rwr` - `t_css` - 1) CK periods | CTRL-X8, X16 | Unbounded | 260 cycles, same reason |
| F-A3 | REQ-MEM-012, SVA-002 | At most one CS# is LOW | CTRL-X8, X16 | Unbounded | 260 cycles |
| F-A4 | REQ-MEM-007, SVA-005 | DQ OE is LOW in a read after the CA phase; RWDS OE is HIGH only in the data phase of a memory write and in the one latency period before it; both are LOW while every CS# is HIGH | CTRL-X8, X16 | Unbounded | 260 cycles |
| F-A5 | REQ-MEM-004, REQ-MEM-008 | CK is LOW while no CS# is LOW, and the first CK edge comes at least `t_css` CK periods after CS# falls; CK# follows `ck_diff` | CTRL-X8, X16 | Unbounded | 260 cycles |
| F-A6 | Section 10.4, DEC-044 | The controller keeps its side of the segment interface (guarantee for AM-4) | CTRL-X8, X16 | Unbounded | 260 cycles |

### 7.2 Group B: AXI interface

| Plan ID | Requirement | Behavior | Config | Goal | Fallback depth and reason |
|---|---|---|---|---|---|
| F-B1 | REQ-IF-001, SVA-001 | BVALID and RVALID stay HIGH and their payload stays stable until the handshake | FE-32, FE-64 | Unbounded | 80 cycles: four requests, one full 64-byte buffer and four responses |
| F-B2 | REQ-IF-001 | R beats come only for an accepted read; RLAST is set on exactly the last beat; the ID matches | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B3 | REQ-IF-001 | One B response per write, never before its address and its last W beat are accepted; the ID matches | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B4 | REQ-IF-002, SVA-001 | At most four reads and four writes are outstanding at the frontend | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B5 | REQ-FUNC-003 | Responses with equal IDs return in request order | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B6 | Section 10.4, DEC-062 | An offered segment stays stable until taken, has 1 to half-buffer units (a wrapped segment up to the full buffer) and stays inside one page and one chip select (guarantee for AM-3) | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B7 | REQ-IF-002, ERR-001, ERR-002 | A request beyond the aperture gets DECERR, a FIXED burst gets SLVERR, and neither creates a segment | FE-32, FE-64 | Unbounded | 80 cycles |
| F-B8 | REQ-FUNC-002 | With `wr_posted` = 0, B comes only after every segment of that write is reported done | FE-32, FE-64 | Unbounded | 80 cycles |

### 7.3 Group C: clock crossings

| Plan ID | Requirement | Behavior | Config | Goal | Fallback depth and reason |
|---|---|---|---|---|---|
| F-C1 | CDC-003 | The ring write pointer that crosses changes in at most one bit per write clock edge | RING | Unbounded | 60 steps: two rounds of the 3-bit pointer with both clocks |
| F-C2 | CDC-003, DEC-049 | The reader never shows an entry that was not written, for any flush and any clock ratio allowed by AM-9 | RING | Unbounded | 60 steps |
| F-C3 | CDC-003 | An entry that is read without an overrun is the entry that was written, in order | RING | Unbounded | 60 steps |
| F-C4 | ERR-009, DEC-064 | When five to seven entries are unread and the write clock then stops, `o_overrun` is set after the synchronizer delay unless a flush or read comes first | RING | Unbounded | 60 steps |
| F-C5 | CDC-005, REQ-RST-002 | The AXI busy level of the asynchronous mode is HIGH in every AXI clock cycle that follows an accepted request without a finished response | BUSY | Unbounded | 60 steps |

The asynchronous AXI bridge is library IP of another repository. It is used here only as part of F-C5 and gets no
properties of its own.

### 7.4 Group D: start-up and idle

| Plan ID | Requirement | Behavior | Config | Goal | Fallback depth and reason |
|---|---|---|---|---|---|
| F-D1 | REQ-CSR-004, SVA-006 | AWREADY, WREADY and ARREADY are LOW until the first start-up is complete | CTRL-X8 and FE-32; pins in TOP-SYNC | Unbounded on the modules, BMC on the top | 40 cycles on the top: reset and one APB write |
| F-D2 | REQ-RST-004, REQ-CSR-004 | RESET# is LOW in reset, while disabled and while the synchronized power-good is LOW; CS# is HIGH at the latest three CK periods after RESET# falls and stays HIGH while RESET# is LOW | CTRL-X8 | Unbounded | 260 cycles |
| F-D3 | REQ-CSR-004, REQ-MEM-005, DEC-058 | An enable with an illegal field never starts the sequence, and correcting the field alone does not start it | CTRL-X8, illegal fields allowed | Unbounded | 260 cycles |
| F-D4 | REQ-RST-002 | `o_idle` = 1 implies every CS# is HIGH, no transaction is active, no command is pending and start-up is complete | CTRL-X8 | Unbounded | 260 cycles |

### 7.5 Requirements without a property

These exclusions were confirmed with the approval of the plan (Q-2).

| Requirement | Reason class | Reason |
|---|---|---|
| REQ-FUNC-001, REQ-IF-003 data content, REQ-MEM-010 | `needs_model` | Data from AXI to RAM and back needs a memory model; covered by the 72 simulation runs |
| REQ-FUNC-004, REQ-PERF-001, REQ-PERF-002 | `needs_model` | Performance; measured in simulation. The CS# limit of a merged burst is in F-A1 |
| Read-after-write hazard of REQ-FUNC-003 | `needs_model` | Candidate for a later round; covered in simulation |
| REQ-CSR-001 to REQ-CSR-003, REQ-CSR-005, REQ-CSR-007, REQ-CSR-008, CDC-001 | `out_of_scope` | Generated register file and its handshake; covered in simulation |
| REQ-MEM-006, REQ-MEM-011 | `out_of_scope` | Exact latency count; candidate for a later round |
| REQ-MEM-009, REQ-CLK-001 | `physical` | Pin timing needs static timing analysis |
| REQ-MEM-013 to REQ-MEM-017 | `out_of_scope` | Command, ID, latency-mismatch and timeout sequences; directed simulation. Their CS# timing is in F-A1 and F-A2 |
| REQ-MEM-001, REQ-MEM-002 | `physical` | Hardware qualification |
| REQ-CLK-002, REQ-CLK-003, REQ-RST-001, CDC-002 | `structural` | Checked by the structure script and elaboration |
| REQ-RST-003, REQ-RST-005, REQ-RST-006, REQ-PWR-001 | `out_of_scope` | Rules for the SoC or sequences across several resets |
| Progress: every request ends, no starvation | `liveness_unbounded` | Not in this campaign |
| Metastability in every crossing | `cdc_metastability` | Needs a sign-off CDC tool |

## 8. Cover plan

Each assertion has a cover with the same number. A pass counts only when its cover was reached in the same configuration.

| Cover | Pairs with | What it shows |
|---|---|---|
| C-A1 | F-A1 | CS# LOW for `t_csm` - 1 periods in a memory transfer after start-up, and the segment continues in a new transaction |
| C-A2 | F-A2 | Two transactions of one chip select with exactly the smallest gap |
| C-A3 | F-A3 | CS#0 used, then CS#1 |
| C-A4 | F-A4 | A read reaches its data phase; a write drives RWDS |
| C-A5 | F-A5 | CK starts after CS# falls and stops before it rises |
| C-A6 | F-A6 | A read segment and a write segment complete |
| C-B1 | F-B1 | A response waits at least two cycles for ready |
| C-B2 | F-B2 | A read of four beats ends with RLAST |
| C-B3 | F-B3 | W data finish before and after the address is accepted |
| C-B4 | F-B4 | Four reads and four writes are outstanding |
| C-B5 | F-B5 | Two reads with the same ID and one with another ID complete |
| C-B6 | F-B6 | A burst is split at a page end and at the chip select boundary |
| C-B7 | F-B7 | One DECERR and one SLVERR response |
| C-B8 | F-B8 | A write with two segments gets its B |
| C-C1 | F-C1 | The pointer wraps from 7 to 0 |
| C-C2 | F-C2 | An entry is read, and a flush discards two entries |
| C-C3 | F-C3 | The tagged entry is read after the ring wrapped |
| C-C4 | F-C4 | The overrun flag rises |
| C-C5 | F-C5 | Busy rises and falls again |
| C-D1 | F-D1 | The first request is accepted after start-up |
| C-D2 | F-D2 | RESET# rises, and power-good falls later |
| C-D3 | F-D3 | A refused enable, then a correct one that starts |
| C-D4 | F-D4 | `o_idle` rises after a transaction |

## 9. Proof strategy

1. Write the wrappers and the property inventory. Load each configuration without checking a property, to find reader errors.
2. Show you the property code, the inventory and the load result. **Second approval**: the first run on the RTL starts only then.
3. Run the covers. An unreachable cover means that an assumption is too strong, so it is resolved before any proof counts.
4. Run group A, then B, C and D: PDR first, k-induction second.
5. When a proof does not finish within 30 minutes, try helper properties on internal counters. Each helper is itself proven.
   When this fails too, run BMC to the fallback depth in configuration CTRL-X8-S and report "bounded", never "proven".
6. Show that the properties can fail: rerun them on RTL copies with one fault each (for example `t_csm` limit off by one, gap
   off by one, both CS# LOW, RLAST one beat early, binary instead of Gray pointer). The copies stay outside the repository.
7. Read the trace of every failure before judging it. A failure is reported as a finding. No property or assumption is
   weakened, and no RTL is changed, without your approval.

At most four jobs run at the same time on this computer (12 threads, 31 GB of memory).

**Files.** `verification/formal/` holds the property code (`props/`), the runner `run_formal.py`, the inventory
`hyperram_property_inventory.csv` and later the report. Working folders and
traces go to the session folder under `work/`. The RTL and the other repositories are not changed.

## 10. Acceptance criteria

1. Every cover is reached in its configuration.
2. Every group A, B, C and D property is proven without a bound, or passes to its fallback depth and is listed as bounded.
3. Both sides of AM-3 and AM-4 pass.
4. Every injected fault of step 6 is found by at least one property.
5. Every failure is explained and recorded as a bug, a specification finding or a property error.

## 11. Open questions

| ID | Question | Options | Recommendation | Answer |
|---|---|---|---|---|
| Q-1 | How should the asynchronous AXI mode treat FR-01 and FR-02? | (a) Correct the specification: with `PARA_AXI_CLK_ASYNC` = 1 the bridge may accept requests before start-up and hold up to four more per direction, and they wait there. (b) Change the RTL so that the pins follow the present text | (a): AXI allows it, no request is lost by waiting, and the bridge stays unchanged | (a), 2026-12-28; done in specification 0.7 (DEC-069) |
| Q-2 | Is the scope of Section 7.5 acceptable for this first round? | (a) Yes. (b) Add the exact latency count and the read-after-write hazard now, which makes the round longer | (a) | (a), 2026-12-28 (DEC-070) |
| Q-3 | Which tool? | (a) The installed OSS CAD Suite. (b) Q3AFORMAL, which must be downloaded first | (a) | (a), 2026-12-28 (DEC-070) |

## 12. Approval record

| Step | Decision | By | Date |
|---|---|---|---|
| Plan, writing and loading of the property code; Q-1 (a), Q-2 (a), Q-3 (a) | Approved | Designer | 2026-12-28 |
| First proof run with the property code, the inventory and the changes FR-06 to FR-10 and AM-8 | Approved | Designer | 2026-12-28 |
| RTL corrections of BUG-031 and BUG-032, FR-11 (DEC-071), corrected ring check with AM-9 (BUG-034), corrected CS# check (BUG-035) | Approved | Designer | 2026-12-29 |
| Tighter situation C-A1 (BUG-036) | Approved | Designer | 2026-12-30 |
