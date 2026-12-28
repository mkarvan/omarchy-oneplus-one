-- OnePlus One (bacon): 1080x1920 at 5.5", so scale 3 gives 360x640 logical.
hl.monitor({ output = "", mode = "preferred", position = "auto", scale = 3 })
-- Never turn rounding on here: rounded corners lock up the Adreno 330.
