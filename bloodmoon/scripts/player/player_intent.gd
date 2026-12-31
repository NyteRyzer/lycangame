class_name PlayerIntent
extends RefCounted
## What the person holding the controls wants this physics step, with no mention of any device.

## Right and forward, relative to the camera. Length is at most 1.
var move := Vector2.ZERO
var sprint := false
var jump := false
var dodge := false
var interact := false
var attack := false
var sense := false
## Held, not pressed.
var aim := false
var use_tool := false
var next_tool := false
## Which of Player.forms to change into, or -1.
var form := -1
