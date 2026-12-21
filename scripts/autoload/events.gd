extends Node
## Global signal bus. Systems keep ownership of their own data; signals only announce changes.

signal loop_ending(reason: String)
signal loop_started(index: int)
signal knowledge_learned(id: String)
signal notify(text: String)
signal prompt_changed(text: String)
signal code_entry_requested(door: Node)
