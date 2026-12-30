class_name PlayerIntent
extends RefCounted
## What the person holding the controls wants this physics step, with no mention of any device.

## Right and forward, relative to the camera. Length is at most 1.
var move := Vector2.ZERO
var sprint := false
var jump := false
var dodge := false
var interact := false
