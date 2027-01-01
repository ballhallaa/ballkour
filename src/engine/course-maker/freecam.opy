#!mainFile "../../main.opy"
#!rulePrefix "Course Maker"

# Freecam (Ultimate + Ability 1, which spectates in other builds; user, 2026-11-19): flying
# as Jetpack Cat, in Freemode, through walls and floors, to place things in the air and get
# around. Leaving it puts Wrecking Ball right where the cat is, walkable or not, still in
# Freemode. Anyone's, as it's no edit.

# Both Freecams' speeds (Movement: Freecam Speed), the course maker's then the spectators': the
# normal speed (the course maker's for control) and Secondary Fire's boost while held, 4 times the
# course maker's in the lobby finder, whose sky is a long way to fly across (user, 2026-12-31)
macro FREECAM_SPEED = 100 if isEditorOn or isLobbyFinderOn else 300
macro FREECAM_BOOST_SPEED = 2400 if isLobbyFinderOn else 600 if isEditorOn else 400
# The crawl, which a tap of Ability 2 turns on or off (user, 2026-11-22: was Ability 1
# held, in the spectators'): 20% of either speed, the boost's too (user, 2026-11-22: was 33%)
macro FREECAM_CRAWL = 0.2
# A key held for something else, so neither Freecam key changes the speed: Ultimate's
# shortcuts, and the course maker's chords (Lock, with Interact) or the spectators' Ability 1 ones
# (Ability 1 + Ability 2 is X-Hair Player)
macro freecamChord = eventPlayer.isHoldingButton(Button.ULTIMATE) or (
    isEditorChord(eventPlayer)
    if isEditorOn
    else eventPlayer.isHoldingButton(Button.ABILITY_1)
)
# The Freecam keys held, as one number for Freecam Speed to see changes in: Secondary Fire
# 1, Ability 2 2
macro freecamKeys = (
    eventPlayer.isFiringSecondaryFire()
    + 2 * eventPlayer.isHoldingButton(Button.ABILITY_2)
)
# Secondary Fire's boost while held, else the normal speed, at a crawl if it's on
macro freecamSpeed = (
    FREECAM_BOOST_SPEED
    if eventPlayer.isFiringSecondaryFire() and not freecamChord
    else FREECAM_SPEED
) * (FREECAM_CRAWL if eventPlayer.editorFreecamAt[4] else 1)
# Jetpack Cat is Freecam's in both builds, but in the normal ones only once it's on. It's the
# lobby finder's Preview's too, where it stays put.
macro isFreecamCat = (
    isEditorOn
    or (isLobbyFinderOn and not isInLobbyPreview(eventPlayer))
    or eventPlayer.spectating[2]
) and eventPlayer.getHero() == Hero.JETPACK_CAT


def editorFreecam():
    @Name "Freecam"

    if isEditorOn:
        eventPlayer.editorFreecamAt = [
            eventPlayer.getPosition(),
            eventPlayer.getFacingDirection()
        ]
        if eventPlayer.getHero() != Hero.JETPACK_CAT:
            # Freemode's rules: no mistakes, no clears, every ability
            if not eventPlayer.isInFreemode:
                freemodeInput()
            # The orbs grabbed or grappled this attempt come back, as the cat looks around the
            # whole CP, and Freemode doesn't use them up (user, 2026-12-30)
            eventPlayer.usedThings = 0
            eventPlayer.startForcingHero(Hero.JETPACK_CAT)
            waitUntil(eventPlayer.getHero() == Hero.JETPACK_CAT, 1)
            eventPlayer.disableEnvironmentCollision(true)
            # Jump flies up, even while Grab holds something
            eventPlayer.allowButton(Button.JUMP)
            # Ability 2, which changes the speed (Movement: Freecam Speed), shows as there,
            # but only reads as held (allowAbility), and Ability 1 shows as off (user,
            # 2026-11-22)
            eventPlayer.setAbility1Enabled(false)
            eventPlayer.setAbility2Enabled(true)
            eventPlayer.disallowButton(Button.ABILITY_1)
            eventPlayer.disallowButton(Button.ABILITY_2)
            # The crawl off, and a key still down from the way in isn't a tap
            eventPlayer.editorFreecamAt[5] = freecamKeys
        else:
            eventPlayer.startForcingHero(Hero.WRECKING_BALL)
            waitUntil(eventPlayer.getHero() == Hero.WRECKING_BALL, 1)
            # Wrecking Ball's roll, and Ability 2 for its chords, once the cat's gone (as the
            # cat, an Ability 1 still down from Ultimate + Ability 1 would fire its own), and
            # not while the Controls list holds them back (it gives them back as it closes)
            if not eventPlayer.isViewingCtrlsHud:
                eventPlayer.allowButton(Button.ABILITY_1)
                eventPlayer.allowButton(Button.ABILITY_2)
            # The roll, which the cat had off. Set Abilities below turns Adaptive Shield off.
            eventPlayer.setAbility1Enabled(true)
            eventPlayer.enableEnvironmentCollision()
            eventPlayer.setMoveSpeed(100)
            setCpAbilities()
        # The swap can put the hero elsewhere. Wrecking Ball lands right where the cat was,
        # walkable or not, so it can stay out of bounds (user, 2026-11-21; always since Misc.'s
        # Out of Bounds toggle went for more CPs, 2026-11-27)
        eventPlayer.teleport(eventPlayer.editorFreecamAt[0])
        eventPlayer.setFacing(eventPlayer.editorFreecamAt[1], Relativity.TO_WORLD)
        # Grab sends its keys again, as the swap changed Jump and Ability 2
        forgetGrabButtons()
        # Wrecking Ball came back with the grapple's CP cooldown from before the cat (user,
        # 2026-12-15). Freemode has none, and every other way out resets the CP, which gives
        # it back too, so the grapple comes back off cooldown, a tick on so it sticks to the
        # new hero.
        if eventPlayer.getHero() == Hero.WRECKING_BALL:
            wait()
            eventPlayer.setAbilityCooldown(Button.SECONDARY_FIRE, 0)


# The course maker's cat with the wheel closed: the height it had as Crouch went down, and when,
# which the Wheel goes back to if it opens soon after. Global rules, as eachPlayer ones are
# full (workshop-eachplayer-rule-budget); the Wheel runs first in a tick, so these miss the
# press that opens it.
rule "Freecam Crouch":
    @Condition isEditorOn == true
    @Condition editorPage == -1
    @Condition editorPlayer.getHero() == Hero.JETPACK_CAT
    @Condition editorPlayer.isHoldingButton(Button.CROUCH) == true

    editorPlayer.editorFreecamAt[2] = editorPlayer.getPosition().y
    editorPlayer.editorFreecamAt[3] = getTotalTimeElapsed()


# Interact held first, Crouch is the wheel's, so it doesn't fly the cat down at all
# (user, 2026-11-21). It still reads as held, so the wheel opens and keeps it off.
rule "Freecam Interact":
    @Condition isEditorOn == true
    @Condition editorPage == -1
    @Condition editorPlayer.getHero() == Hero.JETPACK_CAT
    @Condition editorPlayer.isHoldingButton(Button.INTERACT) == true

    editorPlayer.disallowButton(Button.CROUCH)
    # A Crouch from before isn't this wheel's
    editorPlayer.editorFreecamAt[3] = 0
    waitUntil(
        not editorPlayer.isHoldingButton(Button.INTERACT) or editorPage != -1,
        Math.INFINITY
    )
    if editorPage == -1 and editorPlayer.getHero() == Hero.JETPACK_CAT:
        editorPlayer.allowButton(Button.CROUCH)
