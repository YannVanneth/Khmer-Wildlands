class_name VillagerData
extends Resource
## A neighbour's tastes: gifts they love, like or dislike (anything else is "nice"),
## the present they give a good friend, and what they ask for on the sala board.

@export var id: StringName
@export var loves: Array[StringName] = []
@export var likes: Array[StringName] = []
@export var dislikes: Array[StringName] = []
@export var present: StringName = &""       # given once, at three hearts
@export var present_amount := 1
@export var asks: Array[StringName] = []    # items they may request (none = never asks)
