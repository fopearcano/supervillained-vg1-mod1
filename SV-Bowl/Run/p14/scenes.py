import re
t=open('/home/user/supervillained-vg1-mod1/SV-Bowl/Run/p14/measure/compare-new.md').read()
k=t.split('## Route knight')[1].split('## Route')[0]
row={m[1]:[c.strip() for c in m[2].split('|')] for m in re.finditer(r'^\| (\d\.\d) \| (.*)\|$',k,re.M)}
SEEN={
'1.0':('The park as delivered: Treats, pee, the pug at the bowl; played on its own (Treat lines, card, controls)','test_park_and_lane, smoke walk, websmoke'),
'1.1':('Bucket on, head up to the ivy gate; HE DOZES OFF. / I WAS KEEPING MY HEAD UP.','test_park_and_lane, test_ch1_hooks'),
'1.2':('Five lessons, one exercise each (dark corner, race, gate push/bark); a lost race goes on','test_park_and_lane, test_ch1_hooks'),
'1.3':('Sbrimbrulon drinks beside the bowl, seen; the pug over the rim, YOU KNOW THE TOLL., the gang, the bowl dragged, the long way (REPAIRED: his back hid the bowl)','test_bowl_pilot'),
'1.4':('The ball, Gomona and Menomale barked off or run from; both answers','test_park_and_lane, test_ch1_hooks'),
'1.5':("IF I WERE A KNIGHT, THEY'D LET ME DRINK. once, after either ball answer and under mashing; ball by the bed; sleep",'test_park_and_lane'),
'2.1':('JERUSALEM... WHAT THEY PREACHED. / NOBODY SAID ANYTHING ABOUT EGYPT.; the helm','test_vow_and_armour'),
'2.2':('The vow in the lulls, THE LITTLE ONE TOO?; name at the bottom of the list; conditional toll (staged)','test_vow_and_armour, test_toll'),
'2.3':('Sword, belt, shield; Jack barked off the road; the fight with foes','test_vow_and_armour, smoke controls'),
'3.1':('Ships, then EMPTY BERTHS: too many ships','test_venice_debt'),
'3.2':('Bowl round the island, handed to the Marshal (first handoff); 36,000 and his 34,000; toll met','test_venice_debt, test_toll'),
'3.3':("The marshal's memory; weep in the quiet",'test_venice_debt'),
'3.4':('UNTIL YOU PAY, NOBODY LEAVES.; bread seller followed; loaf handed over (second handoff); WHERE ARE THE TURKS?','test_venice_debt'),
'4.1':('Stores to the galleys; Jack cuts across; the trumpet game','test_sea'),
'4.2':("Three horses, Watson's bucket (CLONG., OOPS, MAN.), (NOW I AM THIRSTY TOO.)",'test_sea'),
'4.3':('Four men, four destinations; NOWHERE, UNTIL THE DEBT IS PAID.','test_sea'),
'5.1':('IN THE POPE\'S NAME I FORBID THIS ATTACK.; the choice said out loud','test_zara'),
'5.2':('Ladder, cross above the wall, red cloth to the common pile; toll met','test_zara, test_toll'),
'5.3':('THE BRAWL SPILLS INTO YOUR STREET; three orders that differ (no new line needed)','test_zara'),
'5.4':("The barons' letter; WE CAN WAIT.",'test_zara'),
'5.5':('NOBODY SAILS IN WINTER. over the sail; the JERUSALEM card (REPAIRED: the line above it was clipped under 216 px)','test_zara, test_story_ui'),
'6.1':('Short rations, the half loaf shared; toll met','test_winter, test_toll'),
'6.2':('The prince heard of in three voices, the council tent','test_winter'),
'6.3':('PUT MY FATHER BACK... I WILL PAY.; on their knees; the choice','test_winter'),
'7.1':('Walls, roofs, domes; WHO ARE THEY BRINGING US?','test_pierre'),
'7.2':("The blind Doge's banner ashore; the stand",'test_pierre'),
'7.3':("Pierre's walk: hold, walk, gallop; WE DO NOT TURN BACK",'test_pierre'),
'7.4':('The household, the lamp, a purple cushion EXACTLY LIKE THE ONE AT HOME','test_courtyard'),
'7.5':('Empty chests; the woman led home through the smoke (REPAIRED: her name was clipped upright)','test_courtyard, test_story_ui'),
'7.6':('A DIFFERENT CROWN, LITTLE KNIGHT.; walk, do not run (no new line needed)','test_courtyard'),
'7.7':('FRIDAY FAILS; the oath sworn, Jack\'s crossed paw; the hole; his sleeve','test_oath'),
'7.8':('Clari and Niketas on facing pages; Jack drags the girl past the gate to where Zampano stands; the call in a lull or Niketas\'s (REPAIRED: the three were hidden)','test_oath, test_ch7_hooks'),
'7.9':('The lamp in the street, the woman behind it; declare or keep; the sacks; the empty pedestal; toll (staged)','test_lamp, test_toll'),
'8.1':('Scraps of the dream before the strays; reality hums back','test_homecoming'),
'8.2':('Tells it with his own words, or ...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS.; the lamp; one drawing','test_homecoming, test_oath'),
'8.3':('The pair of 1.3: he walks on, the pug steps aside, DRINK, the bowl back at the rim, then the title (REPAIRED: the title covered the drink)','test_homecoming'),
'8.4':('Ball through the bars, I STAYED.; Sbrimbrulon drinks beside the bowl; CUT. (REPAIRED: his back hid the bowl)','test_homecoming'),
}
print('| Scene | Technical (automated) | What the footage shows (muted frames, bot-played) | Comprehension | Words to dismiss, dialogs, longest run | In control s | Scene s | Human time |\n|'+'---|'*8)
for s,(a,b) in SEEN.items():
    r=row.get(s)
    if r: x='%s; %s; %s'%(r[0],r[3],r[4]); f=lambda c:sum(float(c.split('->')[i]) for i in (0,)); w0=float(r[6].split('->')[0])+float(r[7].split('->')[0]); w1=float(r[6].split('->')[1])+float(r[7].split('->')[1]); c='%.1f -> %.1f'%(w0,w1); ti=r[8]
    else: x=c=ti='not in the campaign runner (played by the Green Zone flow)'
    print('| %s | pass: %s | %s | pending | %s | %s | %s | pending |'%(s,b,a,x,c,ti))
