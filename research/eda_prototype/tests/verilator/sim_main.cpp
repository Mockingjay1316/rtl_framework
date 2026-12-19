#include "Vcounter8.h"
#include "verilated.h"
#include <cstdio>
int main(int argc, char** argv) {
    VerilatedContext* ctx = new VerilatedContext; ctx->commandArgs(argc, argv);
    Vcounter8* top = new Vcounter8{ctx};
    top->clk = 0; top->rst_n = 0; top->en = 0; top->eval();
    top->rst_n = 1; top->en = 1;
    for (int i = 0; i < 300; i++) { top->clk = 1; top->eval(); top->clk = 0; top->eval(); }
    // 300 mod 256 = 44
    int ok = (top->count == 44);
    printf("%s count=%d\n", ok ? "PASS" : "FAIL", top->count);
    top->final(); delete top; delete ctx; return ok ? 0 : 1;
}
