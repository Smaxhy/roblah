# Playing with friends: what to turn on, and a test for two

Alone, you play on a public server with other people. With friends, you get a server of your own.
Rankings, guild results, the auction and big news are the same on both.

**A server of your own only works in the published game.** In Studio the game tells you so, and you can keep
playing.

## Turn on

1. **Publish the game.** In Studio: **File > Publish**. The Rojo build alone isn't enough. After an
   update, publish again, and shut down the old servers so everyone is on the same version.
2. **Let your friend in.** On the [Creator Dashboard](https://create.roblox.com/dashboard/creations):
   your game > **Publish settings > Manage Audience > Manage access**.
   - **Public** with **Friends** on: only your Roblox friends can play. Good for this test.
   - **Public** with **Friends** off: everyone can play.
   - Roblox asks for an age check and a few questions first. Your account must be 2 days old.
3. **16 players a server.** On the Creator Dashboard, in the settings of the place, set the most
   players in a server to **16**.

You don't need to turn on anything else. Saves and private servers work by themselves in a published game.

- Leave **Allow Third Party Teleports** off. It is for games you don't own.
- Leave **Enable Studio Access to API Services** off on the live game: with it on, Studio writes in
  the real saves. Use a second copy of the game if you want to test saves in Studio.

## The test (you and one friend, about 10 minutes)

You must be Roblox friends. Both of you join the published game and have a life. Remember your age
and your money.

1. **Ask.** On the title press **WITH FRIENDS**, then **Ask** next to your friend's name.
   *Your friend sees "PLAY TOGETHER?" and presses **Join**. You see them as READY.*
2. **Go.** Press **PLAY TOGETHER**.
   *The screen goes dark for a moment, then you are both back in your lives, with the same age and
   money. Walk into the city: the two of you are the only players there.*
3. **Come later.** Your friend leaves the game, joins it again, opens **WITH FRIENDS** and presses
   **Join** next to your name.
   *They are back with you, with the same life.*
4. **Still one world.** Put an item up for sale in the **Auction House**. Then, in the city, open
   **Friends > Invite** and press **Back to a public server**. Your friend stays.
   *You see other players again. Your item is for sale on the public server and on your friend's.*
5. **Your life is safe.** Leave the game, wait a minute, and join again.
   *One life, with the right age and money. Nothing is gone and nothing is there twice.*

## The party lobby

- Whoever arrives in a server of your own waits in the LOBBY. Nobody goes into a life or the city alone.
- Only the host picks: new characters or the lives you have, when, where, how hard, how you begin.
- The others press MAKE MY CHARACTER and wait. The host presses START when everyone is READY; all begin at once.
- The host is still on the way: the others see it and can already make their character. Not there after a minute: somebody who is there becomes the host.
- A friend who comes after START goes straight in, as before.
- Test: `LIFESIM_PACK=BitLeveling lune run tests/party_lobby_check`

## Together in the city and in a Gate

This part works on every server. In Studio you can try it with two test players (the **Test** tab, a local server
with 2 players): there the two count as friends. Only leaving and coming back needs the published game.

| What happens | What you see |
|---|---|
| A friend is on your server | The title says **Kai is here** under WITH FRIENDS. Press it, then **GO**: you stand next to them, or in their Gate. On one server friends are one party by themselves, with a gold name over each. |
| You have just come to a friend in the street | One card: "You're with Kai. A Gate together?" Press **TO A GATE**: the taxi takes you there and the Gate's card is open, and Kai gets his line with JOIN. From WITH FRIENDS to both of you inside: 4 presses. The card comes once for each friend, then not again for ten minutes. |
| One of you walks up to a Gate | The other gets one line with **JOIN**, and goes in with them. |
| One of you finds a good thing in a Gate | One small line at the side for the others: "Kai: Galley Cleaver". |
| A friend falls | A red mark for everybody in there: **HELP KAI**, with the seconds left. Hold the prompt where they fell. They see how far away you are, and that you are helping. Still down when the boss dies? They get up next to you, and the win is theirs too. |
| The leader leaves, falls for good or loses the connection | The Gate goes on: "Mina leads now." Everybody keeps their own pay, XP and finds. |
| Your connection drops in a Gate | You never die from it. The first button on the title is **GO BACK TO KAI**: back in next to them, with the Health and potions you had, for as long as somebody still stands in that Gate. Is it over by then? One line says how it ended, and you get the XP for the halls that were cleared. |
| The Gate is won | The results have a row for each of you, with the best thing each found. **SAY THANKS** is one press for everybody. Nobody loses the boss's hoard: whoever goes without opening it has what was in it. |
| You go again | **NEXT GATE WITH KAI** is the first button on the results. Each presses once, and you are both in the next one. Still reading when the other goes? The button says **JOIN KAI**. |
| Three Gates together in one evening | The results count them: "1 of 3 Gates together tonight." The third pays a Gate's crystals once more, to each of you. Once an evening. |

**A quick test for two (published game, 10 minutes).** Go into a Gate together. In the second hall the one who went
in first closes the game: the other fights on. Join again: the title says GO BACK TO. Press it, finish the Gate, and
both press NEXT GATE. After the third Gate each of you has the evening's crystals.

## If something goes wrong

- **GO BACK TO isn't there:** that Gate is over. What you picked up in it is in your life already.
- **"STILL HERE"** came up: Roblox didn't open the server. Your life is fine. Press PLAY TOGETHER again.
- **Your friend isn't in the list:** they must be in the game right now, and be your Roblox friend. It can
  take a minute. **Ask a Roblox friend** sends a Roblox invite instead.
- **Anything else:** press **F9** in the game, open the **Server** log, and send the lines that start with
  `[FriendServers]`, and any red lines, with the number of the step.
