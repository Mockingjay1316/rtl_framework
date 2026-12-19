| RTL | 20 ns | 12 ns | 10 ns | 8 ns | 6 ns |
|---|---|---|---|---|---|
| original | setup -0.46 in-out, slew 132 [def; 1 tried] | setup -2.78 in-out, slew 44 [def; 1 tried] | setup -3.95 in-out, slew 44 [def; 1 tried] | setup -5.16 in-out, slew 44 [def; 1 tried] | setup -6.35 in-out, slew 44 [def; 1 tried] |
| output reg (L=1) | slew 132 [def; 1 tried] | setup -1.05 reg-out, slew 33 [def; 1 tried] | setup -2.63 reg-out, slew 33 [def; 1 tried] | setup -4.24 reg-out, slew 33 [def; 1 tried] | setup -5.85 reg-out, slew 33 [def; 1 tried] |
| in+out regs (L=2) | slew 154 [def; 1 tried] | setup -0.43 reg-reg [R4; 2 tried] | setup -0.22 reg-reg [R1; 4 tried] | setup -2.23 reg-reg [R1; 2 tried] | setup -4.24 reg-reg, slew 44 [def; 1 tried] |
| in+out regs (L=3) | – | – | – | setup -2.25 reg-reg [R1; 1 tried] | – |
| retimed L=1 | slew 99 [def; 1 tried] | slew 99 [def; 1 tried] | setup -0.24 in-reg [R5; 2 tried] | setup -0.30 in-reg,reg-out, slew 99 [def; 1 tried] | setup -1.68 reg-out,in-reg, slew 11 [def; 1 tried] |
| retimed L=2 | slew 162 [def; 1 tried] | PASS (+2.65) [R1; 3 tried] | PASS (+1.05) [R1; 5 tried] | PASS (+0.11) [R1; 3 tried] | setup -0.25 reg-out,in-reg, slew 44 [def; 1 tried] |
| retimed L=3 | slew 115 [def; 1 tried] | slew 115 [def; 1 tried] | setup -0.41 in-reg [R4; 4 tried] | slew 28 [R1; 3 tried] | setup -0.09 in-reg, slew 28 [R1; 2 tried] |
| input-fixed retimed L=2 | – | – | slew 159 [def; 3 tried] | setup -0.06 reg-out,reg-reg [R1; 3 tried] | setup -0.42 reg-reg,reg-out [R5; 3 tried] |
| input-fixed retimed L=3 | – | – | PASS (+0.43) [R5; 3 tried] | setup -0.18 reg-reg [R5; 3 tried] | setup -0.25 reg-reg,reg-out [R5; 4 tried] |
