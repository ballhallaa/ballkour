#!mainFile "../main.opy"
#!rulePrefix "Bot"

# Boop-practice bots (isBotsOn: every editor build, and a course with bot spots): a CP's bot
# spot (cps[cp][BOT_SPOT]) gives everyone on that CP a BOT_HERO bot of their own there,
# all stacked on the one spot, to boop (user, 2026-11-22; bot goal orbs went, 2026-11-26).
# Its owner's boop is the task: it needn't go off the map (user, 2026-11-26). Players deal
# no damage (Player: Joins), so it's full health and only falls. Anyone else's boop snaps it
# back. The editor's Misc. > Spawn Bot
# places a CP's spot, and Select moves or removes it.
macro BOT_MAX = 12
macro BOT_SLOTS = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
# Seconds a booped-off bot takes to come back to its spot
macro BOT_RESPAWN = 2
# Where the player's bot stands: their CP's spot while they play it (not in the lobby or
# spectating), else 0 for none. The finish's only in editor builds, like its objects: one
# placed for the next CP's jump before that CP exists (user, 2026-11-23).
macro myBotSpot = (
    cps[eventPlayer.runCurrentCp][BOT_SPOT]
    if (isEditorOn or eventPlayer.runCurrentCp < lastCp)
    and eventPlayer.hasSpawned()
    and not eventPlayer.isInLobby
    and not eventPlayer.spectating[0]
    else 0
)
# The editor holding a bot spot in Select (an add's or one moved): their own bot stands
# where it's held, as a preview of where it'll go, and follows it each tick (user,
# 2026-11-25). Dropped, the CP's spot is there; Discard sends it back.
macro isBotPreview = (
    isEditorOn
    and eventPlayer == editorPlayer
    and editorPage == EDITOR_GRABBING
    and editorGrab[0] == GRAB_BOT
)


# The bot in the slot Sync makes an arrow for (onDemandFx[4], copied into index as it's
# made, a cheaper read for each use)
macro slotBot = getPlayersInSlot(evalOnce(index), BOT_TEAM)


# Each player's own bot: made, moved, resized or removed as their CP's spot says. Not with a
# condition, which would count toward the each-player rules that close the server
# (workshop-eachplayer-rule-budget): without bots, it's left empty.
rule "Sync":
    @Event eachPlayer
    @Team PLAYER_TEAM

    if isBotsOn and not eventPlayer.isDummy():
        while true:
            # Not while a Prev./Next CP hold (isLoading) runs through CPs: making and
            # removing a bot at each one closed Rialto (2026-11-27 lab N)
            if not eventPlayer.isLoading:
                # The spot, the bot and whether it's the editor's preview (isBotPreview),
                # worked out once a loop into the owner's botSpawn (its scratch, Reset Player's
                # too): each read of myBotSpot cost ~24 elements, of myBot ~11, and they were
                # read 15 times (2026-11-24 trim)
                eventPlayer.botSpawn = [myBotSpot, myBot, isBotPreview]
                if eventPlayer.botSpawn[2]:
                    eventPlayer.botSpawn[0] = editorGrab[4]
                if not eventPlayer.botSpawn[0]:
                    if eventPlayer.botSpawn[1] != null:
                        destroyDummy(BOT_TEAM, eventPlayer.botSpawn[1].getSlot())
                elif eventPlayer.botSpawn[1] == null:
                    if len(getPlayers(BOT_TEAM)) < BOT_MAX:
                        createDummy(
                            BOT_HERO,
                            BOT_TEAM,
                            BOT_SLOTS.filter(
                                lambda slot: getPlayersInSlot(slot, BOT_TEAM) == null
                            )[0],
                            eventPlayer.botSpawn[0],
                            directionTowards(
                                eventPlayer.botSpawn[0], eventPlayer.getPosition()
                            )
                        )
                        getLastCreatedEntity().botSpawn = [
                            eventPlayer,
                            eventPlayer.botSpawn[0]
                        ]
                        # Bots on one spot stack: same-team bots collide, so a second
                        # player's bot got pushed off it. The ball still boops them, as
                        # this is only movement collision (botlab1, user, 2026-11-26).
                        getLastCreatedEntity().disablePlayerCollision()
                        # A new slot's white arrow down over its bot, kept at the screen's
                        # edge while it's off screen (user, 2026-11-26: a bot is hard to see
                        # on a long CP). Shown to the bot's owner while it's up. Made once per
                        # slot, as the slot's next bot uses it too: no icons to keep track of
                        # when bots go.
                        while onDemandFx[4] < len(getPlayers(BOT_TEAM)):
                            # Read by the icon as it's made, in this same tick
                            index = onDemandFx[4]
                            createIcon(
                                slotBot.botSpawn[0] if slotBot.isAlive() else null,
                                slotBot.getPosition() + vect(0, 2.5, 0),
                                Icon.ARROW_DOWN,
                                IconReeval.VISIBILITY_AND_POSITION,
                                Color.WHITE
                            )
                            onDemandFx[4] += 1
                elif eventPlayer.botSpawn[1].botSpawn[1] != eventPlayer.botSpawn[0]:
                    # Its owner's CP changed, or the editor moved the CP's spot
                    eventPlayer.botSpawn[1].botSpawn = [
                        eventPlayer,
                        eventPlayer.botSpawn[0]
                    ]
                    eventPlayer.botSpawn[1].teleport(eventPlayer.botSpawn[0])
            # Each tick for the preview, which moves with the aim
            wait(0.016 if eventPlayer.botSpawn[2] else 0.1)


# The bots of players who left
rule "Remove Left Bots":
    @Event playerLeft
    # Only in builds with bots: a false condition leaves the rule out
    @Condition isBotsOn == true

    while getPlayers(BOT_TEAM).filter(lambda bot: not entityExists(bot.botSpawn[0])):
        destroyDummy(
            BOT_TEAM,
            getPlayers(BOT_TEAM)
            .filter(lambda bot: not entityExists(bot.botSpawn[0]))[0]
            .getSlot()
        )
        wait()


# A booped-off bot back on its spot (Environment Death is for players only)
rule "Respawn":
    @Event playerDied
    @Condition isBotsOn == true

    if eventPlayer.getTeam() != PLAYER_TEAM:
        wait(BOT_RESPAWN)
        # Unless its owner's reset brought it back already (Checkpoint: Reset Player)
        if eventPlayer.isDead():
            eventPlayer.resurrect()
            eventPlayer.teleport(eventPlayer.botSpawn[1])


# Its owner's boop is the bot's task done for the attempt (Completion); anyone else's
# snaps it back (the knockback lab, 2026-11-22)
rule "Knockback":
    @Event playerReceivedKnockback
    @Condition isBotsOn == true

    if eventPlayer.getTeam() == PLAYER_TEAM:
        return
    if attacker == eventPlayer.botSpawn[0]:
        attacker.cpData[BOT_BOOPED] = true
    else:
        eventPlayer.teleport(eventPlayer.botSpawn[1])
        eventPlayer.applyImpulse(
            eventPlayer.getVelocity() * -0.001,
            0.001,
            Relativity.TO_WORLD,
            Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
        wait()
        eventPlayer.teleport(eventPlayer.botSpawn[1])
        eventPlayer.applyImpulse(
            eventPlayer.getVelocity() * -0.001,
            0.001,
            Relativity.TO_WORLD,
            Impulse.CANCEL_CONTRARY_MOTION_XYZ
        )
