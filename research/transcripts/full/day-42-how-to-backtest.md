# Boot Camp Day 42 How to Backtest

https://www.youtube.com/watch?v=NPG_BZ_83fo · transcript from Misbah, 2026-11-29

```
00:00 hello little munchkins hello ah my back
00:07 throbbing
00:10 wait listen
00:12 wait hold on I'm holding it
00:15 oh it wasn't even loud great now it's
00:18 gonna smell bad without you guys even
00:19 knowing what happened
00:21 wonderful I tried to grab the microphone
00:23 so you could hear it it was like a you
00:25 know like not even like a there was no
00:27 noise it was just silent
00:32 um but anyways
00:34 day one of the boot camp of me drawing
00:38 from your guys's ideas because I ran out
00:40 of sheet so
00:43 um today
00:45 we are going to talk about how to back
00:47 test correctly
00:49 um and I'm not gonna lie this is going
00:52 like I'm going to give you what I know
00:56 and not necessarily what you want I'm
00:58 going to give you guys
01:00 I'm going to give you guys
01:02 what I have what I know not what you
01:06 want
01:06 um because a lot of you guys were like I
01:08 want to know how to back test using bar
01:09 replay
01:13 if I'm being real bar replay is not
01:16 necessarily the best way to back test in
01:20 in my eyes the best way to back test is
01:24 just
01:27 purely just literally just going back
01:30 on a full chart
01:32 right just going back to a random day
01:37 scrolling down and saying boom
01:40 let's start here and let's just analyze
01:42 top down and get going and this is the
01:45 reason why first of all on bar replay
01:47 you are pretty much set to one time
01:49 frame
01:51 because if you go so let's say let's say
01:53 you go bar replay on the 15 minute okay
01:60 cool where did this even put us pray
02:05 where are we at
02:08 here we go
02:09 okay cool this is bar replay
02:12 on the 15 minute
02:16 right this is showing us 15 minute price
02:18 action at
02:20 9 45. okay but if we go to daily
02:24 and want to see the daily bias
02:27 it shows you the full Daily candle if we
02:29 want to go to the four hour and see what
02:31 our four hour buy should be it's going
02:33 to show you the full four hour candle if
02:35 we even want to go to the hourly and see
02:37 our hourly bias it shows you the full
02:40 hourly candle
02:41 but that and then when you scale back to
02:43 the 15 it shows you the actual price
02:45 point that you want to see that's the
02:48 issue with bar replay
02:51 it's not live data so what I like to do
02:55 is literally just say all right bro
02:56 we're not we're not using bar replay
02:58 we're just going to scroll back and if
03:00 anything this is this is good the best
03:03 way to test your strategy is through
03:05 live market okay so if if you're like
03:08 fiending to place another trade just do
03:11 this and do what I would call like back
03:14 testing which is literally just spotting
03:15 examples of your strategy coming up
03:17 right the little Aimbot thing that I was
03:19 telling you about right like right here
03:21 boom liquidity sweep breakup structure
03:23 enter right like that stuff's super
03:26 simple
03:27 um like liquidity sweep breakup
03:29 structure boom order block find an entry
03:32 within here scale down into the four
03:33 hour
03:35 okay oops
03:37 okay we see price draws up in there okay
03:40 maybe you scale down to one hour find
03:42 more confluences in there this is how I
03:45 would want to back test
03:46 not necessarily on bar replay everyone
03:49 asks how do you how can you do it
03:51 correctly it's whatever works for you
03:53 whatever helps you learn and develop
03:56 your skill for your strategy better
03:59 and this just takes time right a lot of
04:01 trading is just individual and personal
04:03 okay so like for me you know maybe bar
04:07 replay works for you for me it didn't
04:09 because I had I was stuck to one time
04:10 frame and I and you you couldn't like
04:13 adapt to the overall bias and that's a
04:16 huge part of trading if you don't know
04:17 your daily bias if you don't know High
04:19 time frame bias how do you know where
04:21 you're supposed to take a trade on a low
04:23 time frame to
04:24 right you don't know so that's odds are
04:27 right when you go back on bar replay
04:29 you're probably going to get a worse
04:30 risk or sorry a worse win rate on bar
04:34 replay than you would in live markets so
04:36 that's why I always like to judge my
04:38 trading ability based purely off of live
04:40 markets right if you want to back test
04:43 live tests on demo using your strategy
04:46 but when you're back testing just do
04:48 just do target practice
04:51 right boom go on go on The Daily what
04:55 break of structure cool what's this
04:57 order block cool enter right like it's
05:00 these types of things that like you just
05:02 want to get good at so like
05:04 on on all those
05:07 um
05:08 on all the videos of me saying like oh
05:10 like this is how you spot order blocks
05:11 this is how you spot for Value gaps this
05:12 is how you do this this is how you do
05:14 that we're all talking about our
05:15 building blocks just do that repeatedly
05:17 right remember our homework for the
05:19 order block day the fair value Gap day
05:21 the liquidity sweep day and the break of
05:23 structure day just do those over and
05:25 over again that's that for me is what
05:28 works best compared to going into bar
05:30 replay not understanding daily bias and
05:33 then like also if you go into bar replay
05:36 just put it here
05:39 the price is at that
05:40 um
05:42 if you could put price in a bar replay
05:44 and you just like start playing it and
05:46 you're like waiting for price to get to
05:47 your area
05:50 and you let's say you start off and you
05:52 like see okay cool this is where price
05:54 is at on the hourly this is where prices
05:56 at on The Daily this is this is where
05:58 like all of it's at right
05:60 and you make your daily bias or you make
06:02 your trade bias based off this
06:04 but then you just stay on the 15 minute
06:06 and you just see price develop and
06:07 you're waiting for your areas to get hit
06:09 what happens if they don't get hit and
06:10 you just let price develop for like a
06:13 while
06:15 right then your whole right boom hourly
06:19 break of structure what happens if we
06:20 were bearish
06:22 we're not seeing that on the 15 minute
06:25 and we're probably still going to be
06:26 looking for shorts
06:28 right so that's why I like trading on
06:30 live market way better
06:33 than Trading
06:35 actual like
06:37 backwards Market because one it doesn't
06:39 give you like all it it's lagging bro
06:43 like it's not
06:45 it's nothing comparison live moving
06:48 market and also
06:49 another thing right maybe you do have a
06:52 good way to trade on bar replay
06:55 another thing with back testing it
06:56 doesn't bring the emotions in because
06:58 candles as they're forming
07:01 right let's say this is a Candlestick as
07:03 it's forming it's going up down up down
07:05 up down up down
07:07 right creating its Wicks and it's
07:09 scaring you that's causing emotions
07:11 that's that's freaking you out versus on
07:12 bar replay it's going like this
07:15 bar
07:17 next bar
07:21 next bar right it's just going bar for
07:23 bar bam for band
07:25 for band
07:27 um
07:28 right so
07:32 it doesn't have like like I'm I'm sure
07:35 you guys will understand this because
07:36 you guys are Traders but like you know
07:38 when a candle's forming and it's like
07:40 that causes emotion right you're like
07:43 right like and that doesn't come out in
07:45 bar Replay that only comes out in live
07:47 trading again
07:50 so the best thing that I would say for
07:52 you
07:53 for back testing
07:55 if you do if you can't trade live right
07:57 like over the weekend best thing that
07:59 you could do
08:00 is go back over the previous week
08:03 every single day
08:05 find one or two good trades that you
08:06 could have taken on a on a pair and then
08:09 find all of our building blocks
08:11 throughout those days right liquidity
08:13 sweep break of structure where is Market
08:15 going right like just boom Envision it
08:17 and then as it's as you do that then
08:20 it'll be come a lot easier when it's
08:23 time to actually trade on live markets
08:25 to be able to spot it to be able to like
08:27 boom it's right here boom it's right
08:28 here right
08:30 all that it will be way way easier
08:33 okay like what's this boom liquidity
08:35 Suite boom break your structure right
08:36 like
08:37 you'll be able to just like boom
08:39 instantly Target it every single time
08:42 and it'll just become robotic and then
08:45 from there you got your strategy you got
08:47 your building blocks you're able to spot
08:49 them in a live market what's lacking
08:51 that headspace that psychology
08:54 okay so and then once you figure that
08:56 out it's like dog you're you should be
08:58 profitable
08:60 okay and if you're not then let's start
09:02 chipping away at those small the small
09:04 little mistakes okay and that's what my
09:06 goal is
09:07 to do with the further videos obviously
09:09 this first video isn't really covering
09:11 anything that has to do with small
09:12 mistakes but a lot I saw a lot of people
09:14 asking about back testing so this would
09:16 be my back testing strategy relatively
09:19 short video today
09:20 um again I said that these next upcoming
09:23 videos will be relatively short because
09:26 you know we've covered the bulk we've
09:28 covered the big the big stuff
09:31 um
09:32 and now we're just kind of
09:33 chipping away at these small things at
09:36 these things that you guys need to need
09:38 to learn and still understand that just
09:39 come with market experience and
09:40 hopefully I can accelerate you guys and
09:42 push you guys through that so boom how
09:45 to back test properly got it okay so
09:48 this weekend you got something to do
09:50 Aimbot practice and then once this next
09:52 week starts up you know do your live
09:54 trading do it on demo if you're not
09:56 profitable yet do it on a baby live
09:59 account whatever you guys need to do
10:00 okay with that being said catch you boys
10:03 tomorrow for another boot camp video
10:05 also my filmer and editor comes tonight
10:08 and I want to start doing Vlogs every
10:11 single day for the next month along with
10:13 these boot camp videos and along with
10:14 trade recap videos pumping out content
10:17 for you guys because I love you
10:20 all right so with that being said I'll
10:23 catch you
```
