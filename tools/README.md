# Test tools

Written while testing, and kept as they were used. They run **on the phone** unless noted, after copying them there with
`scripts/phone-put.sh`.

| File | What it does |
| --- | --- |
| `soak.sh` | 7 minutes of 3D tests while terminals open and close |
| `omsoak.sh` | 4 minutes of Omarchy panels, btop and theme switches, with screenshots |
| `plug.sh` | Opens every moarchy app once and takes a screenshot |
| `bench.py` | Short speed test |
| `burn.py SECONDS` | Full load on all cores, checked for wrong results, with heat and speed |
| `clk.py` | Measures each core's real speed |
| `swipe.py` | Steady swipes, reporting screen and graphics activity (needs sudo) |
| `tap.py X,Y ...` | Taps the screen at these pixels (needs sudo) |
| `shot.sh REMOTE LOCAL` | On the computer: copies a screenshot off the phone (uses `unb64.py`) |
| `tryboot.sh IMAGE` | On the computer: **writes a kernel to the boot partition**, checks it and restarts. It expects lk2nd 23.1-r0 to be there already |

`scripts/trials.sh` is the test that tied the freezes to rounded corners.
