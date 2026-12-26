// Simulation main of the coverage testbench (Verilator, --timing). Usage: Vcov_bin +cov_out=<file>
#include <cstring>
#include <memory>
#include <string>
#include "Vcov.h"
#include "verilated.h"
#include "verilated_cov.h"

int main(int argc, char** argv) {
    const std::unique_ptr<VerilatedContext> ctx{new VerilatedContext};
    ctx->commandArgs(argc, argv);
    std::string out = "coverage.dat";
    for (int i = 1; i < argc; ++i)
        if (!std::strncmp(argv[i], "+cov_out=", 9)) out = argv[i] + 9;
    const std::unique_ptr<Vcov> top{new Vcov{ctx.get()}};
    while (!ctx->gotFinish()) {
        top->eval();
        if (!top->eventsPending()) break;
        ctx->time(top->nextTimeSlot());
    }
    top->final();
    ctx->coveragep()->write(out.c_str());
    return 0;
}
