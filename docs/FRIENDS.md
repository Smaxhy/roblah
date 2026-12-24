# Playing with friends: what to turn on, and a test for two

Alone, you play on a public server with other people. With friends, you get a server of your own.
Rankings, guild results, the auction and big news are the same on both.

**It only works in the published game.** In Studio the game tells you so, and you can keep playing.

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

## If something goes wrong

- **"STILL HERE"** came up: Roblox didn't open the server. Your life is fine. Press PLAY TOGETHER again.
- **Your friend isn't in the list:** they must be in the game right now, and be your Roblox friend. It can
  take a minute. **Ask a Roblox friend** sends a Roblox invite instead.
- **Anything else:** press **F9** in the game, open the **Server** log, and send the lines that start with
  `[FriendServers]`, and any red lines, with the number of the step.
