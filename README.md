# LOVN
#### a vnds reader written using love2D and vnds-lua
wip, but as far as i can see, it is working perfectly as long as games meet the following requirements:  
- use the standard screen size of 256x192
- all the ressources have been extracted (no ZIPs)
- the games does not make use of "==" in setvar. games doing this are nonstandard, and i do not want to make my code less readable to adapt to something that is a simple find and replace.

## TODO (in order):
- save/backlog/other menu
- support multiple game resolutions
- support multiple device resolutions
- make sure we have love2D 10.x support so it can run on an xperia play
- make it also work with touch and keys. (should be somewhat trivial) 
- better support for vita vnds games (may require some lua tweaks)
- support for images in choices (this is not a standard feature but games do make use of it
- support for text colors (this is technically a standard feature but no game makes use of it)

have fun
