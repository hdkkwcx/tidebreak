class_name CabTalk
extends RefCounted
## What is said in and about the cabs of Kestrel: over the radio by Rafe, and by those on the seat beside her.

const NAMES: Array[String] = ["Odile", "Bastien", "Marta", "Yusuf", "Pell", "Ingrid", "Anders", "Rosa", "Mirek", "Tilda", "Osric", "Nevena", "Hanne", "Corvin"]

const RADIO: Array[String] = [
	"Kestrel to all cars. That is you, Varga. One waiting, over.",
	"There is somebody on the kerb with a suitcase and an opinion. Over.",
	"Next one rang twice. Once to order, once to say they are not in a hurry. They are. Over.",
	"I have a voice for you, no name. It said 'the usual'. We do not have a usual. Over.",
	"One fare, two bags, no dog. I asked about the dog. Over.",
	"They want a driver who does not talk. I said I would send you. Over.",
]
const CHAT: Array[String] = [
	"My brother drives too. He says the trick is to know where you are. He has never been on time.",
	"Is that a tin gull on your key ring? No? Then I am sorry I said anything.",
	"I used to take the cable car. Then I looked down.",
	"Do not mind me, I am counting street lamps. There are fewer every year.",
	"You have mechanic's hands. My aunt had them. She could hear a bad bearing through a wall.",
	"I am going to say sorry to somebody. If I get out again at once, do not drive off.",
	"They are widening the quay. For whom, I ask. Nobody has got wider.",
	"I had a boat until the spring. Now I have a view of where the boat was.",
	"This is the good seat. The other firm's have springs that know your name.",
	"I have left the stove on or I have not. We shall both find out.",
]
## What they say to a drive that is getting worse, by what they mind.
const MINDS := {
	&"brake": ["There was no need to stop quite so completely.", "My hat is on your floor.", "I should like to arrive with my own teeth."],
	&"bend": ["That was a corner. I felt all of it.", "I am sitting on your side now.", "The road turned, I noticed. My stomach is still going straight on."],
	&"knock": ["What was that? Do not tell me what that was.", "You have hit something. I am not a mechanic, but you have.", "I shall say I was never here."],
	&"late": ["I had hoped to be there while it is still today.", "We have been past this lamp before.", "No, no. They are used to waiting. They were."],
}
const OUT_NOW := "Stop. Let me out here. I would rather swim."
const THANKS: Array[String] = ["That was a pleasure. I shall ask for you.", "I never once looked at the road. Take that as it is meant.", "Keep the change. All of it.", "Smooth as the ferry on a Sunday."]
const FAIR: Array[String] = ["Well. We are here.", "Thank you. I shall walk the next bit, I think.", "There you are, and a little over."]
const POOR: Array[String] = ["Here. Exactly here, and exactly what the meter says.", "I am going to stand on this pavement for a while.", "Tell your firm I took the tram."]

## Those who are out of the ordinary, by what makes them so: what they say as they get in.
const ODD := {
	&"hurry": ["The ferry leaves with me or without me. I would like it to be with. Never mind the bends!", "I have a wedding in four minutes. Not mine. I have the rings.", "Drive as if you had stolen it. You have not, have you?"],
	&"asleep": ["Wake me when... we...", "Eleven hours on the crane. Just go gently, and I...", "I am only resting my eyes."],
	&"lost": ["So many bags today. I always forget one, my sister says.", "Hold this a moment. No, I shall put it here beside me.", "I have three things with me. Remind me of that. Three."],
	&"runner": ["Nice cab. Heavy doors, have they? Good locks?", "Just at the corner there. I shall have it ready.", "I pay at the end, yes? That is how it goes, at the end."],
}
const WOKEN := "What? Where? Who are you? Is this the cab?"
const SLEPT := "Are we there? I dreamt I was a parcel. A happy one."
const IN_TIME := "You did it! I take back what I shouted. Here, and here!"
const TOO_LATE := "There it goes. I can see it from here. That is the ferry. That is the back of it."
const RUNS := "Hey! That one has not paid!"
const CAUGHT := "All right, all right! Take it. You run like somebody who mends engines for fun."
const LET_GO := "Let them run. I know that coat, and it goes on the wall. Half of it is on the firm. Over."
const HURT := "I said catch them, not flatten them. I did not hear this. Over."
const KEPT := "The last one rang about something on the seat. I said nobody had found it. I do not like saying that. Over."
const BROUGHT: Array[String] = ["You came after me with it? Nobody does that. Please, have this, I was going to give it away.", "My sister will never believe it. Here, for you. No, I insist.", "I had not even missed it yet! Take this, I have two."]
const LEFT := {&"umbrella": "an umbrella", &"tin_ferry": "a tin ferry", &"glass_float": "a glass float", &"postcard": "a postcard, stamped and not sent"}
const GIVEN: Array[StringName] = [&"token", &"postcard", &"tin_ferry", &"glass_float", &"umbrella"]


static func one_of(lines: Array, rng: RandomNumberGenerator) -> String:
	return lines[rng.randi() % lines.size()]
