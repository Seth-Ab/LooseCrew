class_name ContractScript
extends RefCounted
## What happens during one contract, besides the trip: the incidents, the cargo, and how
## it ended. A contract names its script in ContractDef.events, and most have none. The
## scripts are in scripts/systems/contract_scripts/.
##
## Only the host has one, from when the contract is taken until it's given up or paid for
## (ContractEvents). It holds nothing the other peers need: whatever it does shows in
## items and ship systems, which replicate themselves.

## Which of its endings it was, for logs. "" until the ship has docked.
var ending := ""
## How much of the full pay the customer pays, from 0 to 1.
var pay_share := 1.0
## What the customer says with the payout, or "".
var pay_line := ""

var events: ContractEvents


## The contract was taken: put its cargo aboard.
func on_taken() -> void:
	pass


## Every physics tick until it ends.
func on_tick() -> void:
	pass


## The ship docked at the job's place: set the ending and what it pays.
func on_docked() -> void:
	pass


## The crew has been paid.
func on_paid() -> void:
	pass


## The crew gave the job up: take its cargo away.
func on_given_up() -> void:
	pass
