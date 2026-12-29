#!/usr/bin/env python3
"""The plans' words: python3 -I texts.py <plans.json to write>. Level 5's come from page/plans.json (kept as first written)."""
import json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__))
five = [p for p in json.load(open(HERE + '/page/plans.json'))['plans'] if p['id'][0] == '5']
P = []
def p(id, stage, title, lead, see, idea='', fire='', **names):
    P.append({'id': id, 'stage': stage, 'title': f'{id} {title}', 'lead': lead, 'see': see, 'idea': idea} | ({'names': names} if names else {}) | ({'fire': fire} if fire else {}))

p('1.0', 'greenzone', 'The Green Zone', 'The free walk through the park: eat, clean up, avoid foul patches, bark. The labels show how far along the road each event starts; the exact place depends on where he is.',
  'The road runs straight through five clearings, and each has a loop round it. The events are tied to progress along the road, so no place off the road has an event of its own, only treats.',
  'one event that only happens on a side loop, so leaving the road is a choice with something at stake.')
p('1.1', 'neighborhood', 'A bucket on his head', 'From the sandpit to the ivy gate, turning to keep the bucket from slipping over his eyes.',
  'One short line across the top of the park. The benches, the lower path and the yard to the south are never needed.',
  'start him at the bottom of the park, so the bucket has a few more bends to slip on.')
p('1.2', 'study', 'What a knight is made of: the study', 'Four small exercises under the desk: follow, cross the dark corner, race Confusione, look in the glass.',
  'All four happen in the first room. The second room, with its rug, table and shelves, is never entered. If he is left behind and loses sight of his father, an arrow now points to where he waits.',
  'put the dark corner in the second room, where he has not been yet.')
p('1.2', 'neighborhood', 'What a knight is made of: the lane', 'The last lesson: get past Jack, then through the gate to the bowl.',
  'Two seconds of walking in a straight line. Jack stands in the only gap, so there is one thing to do.',
  '', crowdA='Neighbour', crowdB='Neighbour', crowdC='Neighbour')
p('1.3', 'neighborhood', 'The toll at the bowl', 'He reaches the bowl, the gang springs out, Watson drags it away, and he has to go round to Santina’s gate.',
  'The way round is a single bend through the hedge and back. The gang stays by the lane once he has turned.',
  'let one of them follow him into the park for a stretch, so the long way round is also a chase. It should stay easy: 8.3 answers this scene.')
p('1.4', 'neighborhood', 'Santina’s ball', 'Gomona and Menomale play keep-away with the ball. Bark them off and bring it back to Santina.',
  'The bot starts beside them and is finished in two seconds. A person has to catch up with them first, so it plays longer, but the park below is not used.',
  'let them run down into the park with the ball after the first bark.')
p('1.5', 'study', 'His own bed', 'Home with the ball in his mouth, one answer, and into the dog bed.',
  'One short walk to bed, on purpose: it is the end of the day. I would leave it as it is.')
p('2.1', 'jerusalem', 'One step from Jerusalem', 'Two ways to Jerusalem’s gate with the helmet slipping: the winding road, or a shorter way through five rows of columns. The gate steps back when he arrives.',
  'There is a choice now. The road is safe, with twenty treats set along it; five lie among the columns. The gap in the long wall saves about six seconds, but as he comes up to a row of columns the whole row takes one step to the right, as the arrows show, so the open lane closes. Walking into a column throws him back and drops the helmet over his eyes. I would leave it as it is until someone has played it.')
p('2.2', 'fair', 'Names on a list: the fair', 'Shout the vow at three places, each time in one of Fulk’s pauses: at the tents, across the fair by the jousting ring, then in front of Fulk.',
  'It is a race against Fulk’s next pause. In the game a yellow ring marks where the vow is heard, and it fills blue when he pauses; as soon as one vow is heard, the arrow names the next place. The jousting ring, which was scenery before, is now the second stop. The bot runs and catches every next pause. Someone who walks sometimes misses one and waits for the one after; nothing is lost by it. I would leave it as it is until someone has played it.',
  prince='A lord', knight='A knight', cook='A cook', householdWoman='A woman')
p('2.2', 'tourney', 'Names on a list: the tournament field', 'Gather 16 alms out of 18, with three cutpurses about and Bagnaskiz on the lists taking a toll.',
  'The alms sit in the corners and on the lists, so the route is a lap of the ring with one dangerous crossing. It is one of the clearer layouts in the game.',
  'let the cutpurses carry alms from one corner to another, so the lap is not always the same.', crowdA='Cutpurse', crowdC='Cutpurse')
p('2.3', 'road', 'A coat of mail too big: the road', 'Five steps in a row: bark Jack off, fetch the arms, charge, spar with three squires, follow Pierre.',
  'Five different things to do in 21 seconds, all on the left half. The field on the right is empty. On the last step, an arrow now points back to Pierre if he falls behind and loses sight of him.',
  '', pilgrim='Jack’s lad', knight='Squire')
p('2.3', 'farms', 'A coat of mail too big: the farms', 'Gather 40 loaves and water skins out of 44 across the farms and the stream.',
  'The longest single walk in the game: 138 seconds and 530 tiles. Loaves and dogs are spread evenly, so the middle repeats itself.',
  'fewer things to collect, grouped by farm, with a different problem at each: dogs at one, Jack’s lane at another, the stream to cross.', pilgrim='Jack’s lad')
p('3.1', 'venice', 'Look at those ships', 'Follow Pierre from the shipyard behind the Basilica to the quay, look at the ships, then count the empty berths.',
  'A long scenic loop through the whole city. Nobody gets in the way at any point, and for the first half the only task is to keep up. Pierre has always waited for him; now, when he waits out of sight, an arrow points back to him, or his name shows above the house that hides him.',
  'a crowd on one of the bridges, so he loses sight of Pierre and has to find him again.')
p('3.2', 'lido', 'The price of passage', 'The bowl goes round twice: six tents, then the whole island, then the lords’ plate, and back to the marshal.',
  'Five steps and three passes over the same ground. The middle one is the real walk, with 26 fares, boatmen, dogs and the toll.',
  'let the second round change something on the island, such as tents already packed up, so the last pass does not feel like the first.')
p('3.3', 'stMarks', 'The art of weeping', 'Take the marshal’s place at the front, kneel, and weep when the church falls quiet.',
  'He moves five tiles; the scene is about listening for the quiet. Moving more would not help it. I would leave the map as it is.')
p('3.4', 'lido', 'Nobody leaves the Lido', 'Carry the boats’ food, follow the bread seller unseen past a guard, listen to the council, and get back.',
  'This time only the shore side of the island is used, about half. The stretch behind the bread seller is the only sneaking walk with a guard in the game, and it has one guard. The seller waits for him, and an arrow now points the way when they lose sight of each other.',
  'send the bread seller through the camp on the right, with a second guard whose beat crosses the first.')
p('4.1', 'sailingQuays', 'Veni Creator: the quays', 'Load 22 stores out of 26: biscuit in the west, water in the south, rope in the east.',
  'Three districts joined by a few bridges, with Jack in the middle. The bridges make the route a real choice.',
  'close one bridge halfway through, when the galleys start to move, so the way back is different.', pilgrim='Dice player')
p('4.1', 'ship', 'Veni Creator: the ship', 'Walk to the bow for the singing, play the parade rhythm game, then go to the stern and watch Venice leave.',
  'There and back along one deck, nine seconds. The game between the two walks carries the scene.', '', venetian='Trumpeter')
p('4.2', 'ship', 'Horses below deck', 'After the rowing-boat game, feed three horses.',
  'All three horses stand within a few steps of the start, so feeding them takes two seconds. The rest of the deck is empty.',
  'put the horses along the deck and let the ship roll, so he has to time each step with the hay in his mouth.')
p('4.3', 'ship', 'Rumours on deck: the ship', 'Ask four men where the fleet is going, then the marshal.',
  'The four men stand in order from stern to bow, so it plays as a straight line of short conversations.',
  '')
p('4.3', 'deckToDeck', 'Rumours on deck: from deck to deck', 'Bring back 18 stores out of 19 scattered over six ships joined by gangplanks.',
  'Six ships and seven narrow planks: every crossing is a decision, and each ship has its own trouble. The smallest of the big walks, and the most varied for its size.',
  'use this pattern elsewhere. Small islands with one problem each do more than one large field.', pilgrim='Dice player', venetian='Sailor')
P += five[:5]
P.append({'id': '5.4', 'stage': '', 'title': '5.4 A letter for Rome', 'lead': 'There is no map for this one: it is played at the writing table, choosing words.', 'see': 'The bot takes three seconds; a person reading takes longer. I would leave it as it is.', 'idea': ''})
P += five[5:]
p('6.1', 'wintercamp', 'Short rations: the winter camp', 'Bring in 40 out of 44 loaves, water skins and firewood, past five stray dogs and Bagnaskiz’s toll.',
  'A 480-tile lap in 118 seconds. The wood on the right and the quay on the left are the two different places; the camp between them is crossed several times.',
  'use the dark: let the light go down as he collects, so the far wood is worth doing first.')
p('6.1', 'winter', 'Short rations: round the tents', 'Take the rations round three tents, then find Aleaume at the last one.',
  'Most of the walk is the hedge corridor before the first tent. The three tents and Aleaume are close together at the end, where the choice is.', '')
p('6.2', 'winter', 'A prince on credit', 'Follow a rumour from the cook to the council tent, then put the offer in order in the rumour game.',
  'It is the same map and nearly the same path as the walk just before it in 6.1.',
  'start him at the other end, or let the rumour cross the camp on the right, which neither walk enters.')
p('6.3', 'island', 'On their knees at Corfu: the camp', 'Follow Pierre the long way to the camp of those who want to stay. Call six of his men with a bark, and bring back the ones who turn away.',
  'It used to be a short diagonal of 17 tiles. Now Pierre goes by the southern shore and the wood, and stops at each for three of his men, who fall in behind him. The dashed red arrows are the ways they turn back: one after the shore, one after the wood, then two at once before the camp. A bark beside a man brings him back; one who gets away is missing from the camp, and nothing worse. I would leave it as it is until someone has played it.',
  prince='The young Alexios', stranger='Barefoot man', clerkA='Clerk', cellarer='Cellarer', preacher='Preacher', burgher='Burgher', crowdA='The sleeper')
p('6.3', 'corfu', 'On their knees at Corfu: the stores', 'Load 20 stores out of 22: water from the springs, biscuit from the town.',
  'The walk pulls to the wood and the town, and the route hardly touches the shore where the fleet lies. Jack and Watson each spoil one area.',
  'bring the stores to the boats in loads instead of all at the end, so the shore comes into play.')
p('7.1', 'city', 'Looking both ways', 'Look at three sights of Constantinople along the quay, then row the young Alexios along the walls.',
  'It used to happen in one corner. Now he lands at the far end of the quay and crosses the edge of the city to see it. Four of our own men stand along the way, busy, and none of them has looked up. Each has a word as he passes. If he LOOKs beside one, the man turns to the city and says what he sees: the yellow labels are those lines. The Venetian looks up by himself at the great walls. At the city of roofs it turns round: people come out on the walls and roofs, the yellow dots, and watch him wherever he goes. None of it scores, and nothing chases him. All four men stand on his way, so the bot takes the same time whether it stops to LOOK or not. I would leave it as it is until someone has played it.',
  cook='A cook')
p('7.2', 'field', 'The Doge’s banner', 'Follow the Doge’s banner ashore while the towers shoot, hold beside it, then carry word to the camp by way of the tents.',
  'The way up and the way back are two different walks now. Red rings are where bolts fell in this run. Yellow circles are the banner’s cover at each volley: nothing falls there, so the treats beside the road mean stepping out between two volleys. If he falls behind and loses sight of the Doge, an arrow now points back to him. Then the straight road burns, and he comes back through the camp on the right. The bot keeps to its edge; the arrow in the game leads between the tents. If the flames close in on him, they now throw him toward the nearest clear ground that still leads to the camp, so he can always get out. I would leave it as it is until someone has played it.', fire='Road that burns')
p('7.3', 'plain', 'Stay beside Pierre', 'Ride level with Pierre at the pace he calls, round two pools, up to the great canal.',
  'Keeping level now means steering as well as matching his pace. The line swings left round the first pool and right round the second, and Pierre changes the pace on the bends. In the game a yellow ring at his right shoulder marks your place, and it turns blue while you are level. Someone who only pushes straight ahead breaks the line two or three times; that only puts them back beside Pierre. I would leave it as it is until someone has played it.', santinaKnight='Lady on the walls', knight='Knight')
p('7.4', 'city', 'A city to visit', 'Four sights in any order: the palace, the Hercules, the carved column and Niketas’s courtyard. There is a fifth for whoever follows the smell of bread.',
  'The one calm look at the whole city: no enemies, and nothing to fail. At the top of the street from the landing Watson smells bread, once, and a line of treats leads up a lane to an old bread seller. Let go of the stick and Zampanò sits; she gives him a loaf, and the Wonders Book gets a page. She is the Greek neighbour who stands up to the pilgrims in 7.5. Walking past her costs nothing. I would leave it as it is until someone has played it.', greek='The bread seller')
p('7.5', 'city', 'Unpaid promises', 'Carry three chests out of the palace, then lead a woman home through the smoke while the fire closes the short streets.',
  'Two real walks now. First down through the palace garden, out by the gate and back to the harbour for the last chest, 77 tiles. Then round by the next street and under the walls, because both short streets burn as he comes to them, 94 tiles. The fire closes streets but no longer traps him: if it shuts him in, it throws him toward the nearest clear ground that still leads home. I would leave it as it is until someone has played it.')
p('7.6', 'palace', 'A third Alexios', 'Walk in with the envoys, hear the marshal, then walk out past the guards without running.',
  'The way in is straight up the carpet. Then the axe-men shut it, and the way out goes round by the side door, the library, the garden and the far hall: 59 tiles, where it used to be 18. The guards there step toward him at half his pace, so he has to keep moving, and running sends him back. If he is sent back or turns round, the arrow now shows the way on from the room he is in. I would leave it as it is until someone has played it.', prince='Alexios IV')
p('7.7', 'breach', 'The hole in the wall', 'After the oath and the bridge game, follow Aleaume’s voice through the hole.',
  'The scene is its two mini-games, 26 seconds of them. The walk is three seconds through a very small map, and it fits.', '')
p('7.8', 'city', 'Whose street was it?', 'Look at the Great Church and the Hippodrome through the streets of 7.4, which have changed, then call out or stay silent in Niketas’s street.',
  'The same landing and the same streets as 7.4, but on the way to the sights nobody is in them. Things lie where they were dropped on the way to the ships, all of them whole: sacks, a table out in the street, a bookshelf. With a line of treats they lead up to the bread seller’s stall. A loaf lies on the ground there, and she is gone. At four places LOOK gives one short line, and the loaf has another for whoever had her bread in 7.4. None of it scores. The stall is off the shortest way, so whoever goes straight to the two sights does not pass it. I would leave it as it is until someone has played it.')
p('7.9', 'city', 'The common pile: the lamp', 'Pick up the lamp, declare or keep it, then go back to the empty pedestal and the column.',
  'A second visit to two sights of 7.4, about 100 tiles. The looking back works, and nothing else happens on the way.', '')
p('7.9', 'burnedQuarter', 'The common pile: the burned quarter', 'Gather 12 treasures out of 16 while looters run for the ships with sacks, then go to the pile.',
  'The busiest walk in the game: six looters, a toll, runners to catch and two posts to bring sacks to. It takes 146 seconds and passes near 85% of the ground.',
  '', **{'crowdA': 'Looter', 'pilgrim': 'Looter', 'venetian!': 'Looter', 'knight!': 'Looter', 'bagnaskizEmperor': 'Bagnaskiz'})
p('8.1', 'dreamScraps', 'Falling to pieces: the dream scraps', 'Collect 16 scraps out of 24 before four strays do, on nine pieces of the dream.',
  'Nine small islands joined by bridges, with the strays racing him. Like the six ships of 4.3, it has a lot of variety for its size.',
  'let a piece fall away after he has cleared it, so the way back keeps changing.')
p('8.1', 'shattered', 'Falling to pieces: the way home', 'With his legs scrambled, follow the knocking and the smell of his bed to the chair leg.',
  'One line from end to end. The route never goes near the four broken pieces on the right.', '')
p('8.2', 'study', 'What he can tell', 'Look round the study, tell the day, choose a drawing.',
  'A quiet scene of looking and answering. I would leave it as it is.')
p('8.3', 'neighborhood', 'The vanguard of the lawn', 'Walk straight to the bowl and drink. Bagnaskiz steps aside.',
  'Twelve tiles in a straight line. It answers 1.3, where the same line was blocked, so its shortness is the point. I would leave it as it is.')
p('8.4', 'longWayRound', 'At Santina’s gate, again', 'The long way round with the ball in his mouth: eat 27 treats out of 34, and bark off strays and cats. Then he pushes the ball through her gate, back on the lawn.',
  'A 485-tile lap in 126 seconds round the pond and through the gardens. It is the last walk of the game, and it plays much like the farms and the winter camp.',
  'bring back one thing from each dream level along the way, so the last lap feels like an ending.')
json.dump({'plans': P,
 'verdict': 'Constantinople has the most ground left, then the plain of 7.3 and Jerusalem in 2.1. In those, new things to do would need no new map. Thirteen maps are already passed near on 90% or more; there, what is missing is change along the way, not space. 1.0 is left out because the bot does not play it.',
 'method': json.load(open(HERE + '/page/plans.json'))['method'].replace('one run of the whole story.', 'one run of the whole story in version 2.1.7, of 28 December 2026.').replace('hardly reads, so a person takes longer.', 'hardly reads, so a person takes longer. 2.1, 7.4 and 7.8 were played both ways; the diagram shows 2.1 by the road, 7.4 without the bread and 7.8 straight to the two sights.')}, open(sys.argv[1], 'w'), ensure_ascii=False, indent=0)
print(len(P))
