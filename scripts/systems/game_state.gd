extends Node
## Autoload `GameState`. Shared ship-wide state that the host owns and the
## clients mirror. It only holds gravity for now. M1 adds the host-owned
## gravity switch and replicates it.

var gravity_on := true
