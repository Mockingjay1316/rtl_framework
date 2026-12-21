#!/bin/bash
# rtlbench verifier entry point (Harbor runs it as root in the separate verifier container).
# Reward 0 is written first, so a reward file planted in /logs/verifier can never count; grade.py overwrites it
# only when it finishes.
mkdir -p /logs/verifier
rm -f /logs/verifier/reward.txt /logs/verifier/reward.json
echo '{"reward": 0}' > /logs/verifier/reward.json
python3 /tests/grader/grade.py /tests/spec.json --work /work --out /logs/verifier
exit 0
