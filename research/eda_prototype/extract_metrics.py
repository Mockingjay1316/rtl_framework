# Usage: python3 extract_metrics.py <final/metrics.json>
import json, sys
m = json.load(open(sys.argv[1]))
keys = [
 "design__instance__count", "design__instance__count__stdcell", "design__instance__area", "design__instance__area__stdcell",
 "design__core__area", "design__die__area", "design__instance__utilization",
 "timing__setup__ws", "timing__setup__tns", "timing__hold__ws", "timing__hold__tns",
 "timing__setup__wns", "timing__hold__wns",
 "timing__setup_vio__count", "timing__hold_vio__count",
 "timing__setup__ws__corner:nom_tt_025C_1v80", "timing__setup__ws__corner:max_ss_100C_1v60",
 "clock__skew__worst_setup", "clock__skew__worst_hold",
 "power__total", "power__internal__total", "power__switching__total", "power__leakage__total",
 "route__wirelength", "route__drc_errors", "route__vias",
 "magic__drc_error__count", "klayout__drc_error__count", "magic__illegal_overlap__count",
 "design__lvs_error__count", "design__lvs_device_difference__count", "design__lvs_net_difference__count", "design__lvs_unmatched_pin__count",
 "antenna__violating__nets", "antenna__violating__pins", "route__antenna_violation__count",
 "design__xor_difference__count", "design__max_slew_violation__count", "design__max_cap_violation__count", "design__max_fanout_violation__count",
 "ir__drop__worst", "design__power_grid_violation__count",
 "synthesis__check_error__count", "design__inferred_latch__count",
]
for k in keys:
    if k in m: print(f"{k:55s} {m[k]}")
print("total metric keys:", len(m))
