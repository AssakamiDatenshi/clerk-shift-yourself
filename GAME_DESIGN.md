# Clerk

## Idea
Clerk is a 2D game with an almost top-down view. The hero has just got a job in an office and must go
the whole way from a downtrodden nerd to a real businessman in a large corporation. The inspiration is
the film "American Psycho": cold corporate aesthetics, an obsession with status and a dark side after
working hours.

## Audience and scale
The game is made for the Shift project. Graphics are minimal: pixel art without complex animation.
The implementation difficulty is such that everything can be built with Claude Code.

## Camera and controls
Almost top-down view, as in classic 2D games. The character walks in four directions: forward, back,
left, right. One action button for interacting with objects and people.

## Levels and floors
The game has five levels, each with its own floor of a large office full of people.

1. **Intern:** the basement with the archive. A grey, grey level where everyone is tired. Money is paid
   only when the hero does all the work, literally grinding it out. No lunches or other mechanics yet.
2. **Clerk:** the open space.
3. **Manager:** glass meeting rooms.
4. **Director:** the top floors.
5. **Boss:** the roof and an office with a red chair.

On every promotion the player is shown an instruction: "Welcome, you are now such-and-such position,
we have heard about you". New mechanics, such as lunches, are introduced gradually with each level.

## Scales and reputation
There are three scales on screen: reputation, money and time, that is, the working day running out.
Reputation has a separate bar that shows how much better the hero has become and how much more is
needed for the next position. Tasks have deadlines. Make it in time and reputation grows.

## What the player does
The core of the game on every floor is running around the office with papers: take an assignment, carry
it to the right spot, beat the deadline. Every new floor adds its own work.

- Archive: sorting documents.
- Open space: reports at the computer.
- Meeting rooms: meetings and signatures.
- Top floors: decisions that affect other employees.

## Employees
The office is full of people, split into two groups.

**Key characters.** Each floor has a couple of people with a name and a personality, for example a nasty
department head or the main reputation rival. You can talk to them, and most often the target for
elimination is chosen among them.

**Other employees.** They come in types, for example sycophant, workaholic and gossip. Each type affects
reputation and suspicion differently: better not to quarrel with the gossip, and the workaholic may set
you up for a deadline.

## Visual style
Pixel art in the spirit of the eighties: cassettes, monitors, neon on a night street.
The palette grows with the hero. The first floor is dull and grey, colours get brighter with every
promotion, and on the boss's roof everything is saturated.

## Sound
In the office, especially on the lower floors, you hear work sounds: keys clicking, paper rustling,
phones ringing. The evening after work sounds like a Friday night: laughter, voices, city noise.
The contrast with the grey office routine must be felt at once.

## Saving and failure
The game saves every morning. It is a roguelike: after a failure everything resets, the hero goes back
to the very bottom, and only run statistics are kept.

**Roulette of fate.** When suspicion reaches the maximum, the hero writes a letter to the boss and a
roulette spins. Its odds are computed beforehand from the player's actions over the whole run. The
result can be demotion, nothing or dismissal. This turns failure into a tense scene instead of a plain
"game over" screen.

## Start of the game
The game starts with choosing a name: the player types it, for example "Arthur". The hero is hired for
the lowest position. In the first days he carries papers around the office and is buried in assignments.

The loading screen shows the office with humour: papers pour down on some nerd. In the office itself
employees sit at computers, someone walks between the desks, and all this feels like a living workplace.

## Day cycle
A day has two parts.

**Working day.** The hero comes to the office, does tasks, talks to colleagues and bosses. He must not
be late for lunch and must hand in work on time. Good work raises reputation and position.

**Evening after work.** The second, dark side of the game opens here; see "Night street" below.

## Night street
After work the hero walks slowly down an evening street and at every place picks one action.

- **Bar:** rest with colleagues, reputation goes up, suspicion goes down.
- **Watches:** buy a watch to keep track of lunch time.
- **Business cards:** order new, better cards.
- **Tailor:** have a suit made; the suit is extremely important in the office.
- **Elimination:** choose a target among rivals.

**The morning after.** The next day the office announces that such-and-such employee has disappeared,
did not come to work and was found dead. Suspicion depends on the hero's earlier interactions with that
person and on his reputation.

## Mechanics
**Business cards.** The main status symbol. The hero creates and improves cards: paper, font,
embossing. A better card gives a bonus to colleagues' respect and to the chance of promotion.

**Position.** A career ladder of five steps: intern, clerk, manager, director, boss. Each step matches
its floor and opens new tasks, mechanics and rivals.

**Lunches.** The lunch schedule is a timer that must not be broken. Being late hurts reputation, and
lunch with colleagues builds connections: suspicion goes down a little.

**Watch.** The hero can buy a watch and use it to know when it is lunch time. Made it in time: status
goes up, and he can buy a proper lunch that raises status even more.

**Appearance.** The hero looks after himself: haircut, clothes, glasses, grooming. At the start he is a
nerd in glasses with a slicked-down bowl cut. Over time the look turns into a confident businessman.

**Car.** A status purchase. The hero starts on foot, then saves for a car to drive to work. The order:
an old rattling Lada, a used German car, and finally a Ferrari or a Lamborghini. The better the car,
the more status.

**Rivals.** After work career rivals can be eliminated. It is a risky path: every elimination raises the
suspicion scale. The player decides how far the hero is ready to go.

**Suspicion.** The player chooses which rival to eliminate, but suspicion may fall on him. The more he
eliminates, the higher the risk, but suspicion fades with time. If suspicion hits the maximum, the
roulette of fate decides the hero's future.

**Money.** The only income is salary for completed tasks. With it the hero buys a watch, lunches,
business cards, clothes and a car.

## Image progression
Start: a nerd in glasses, cheap suit, plain card, walks. Later: a neat style and a good card; the car is
first an old rattling wreck of a Lada, then a used German car. Finale: a flawless businessman, an
expensive suit, the best card, a Ferrari or a Lamborghini, a big office.

## Finale
The last position is boss. The office looks impressive: black glasses, a big red leather chair, a huge
wooden desk.

There is one ending: the hero is killed by someone with a red axe, as in "American Psycho". Cruelty
appears in the game only here, at the very end.

The killer is the hero's assistant, the same character in every run. He appears on the third level and
simply runs around the office, making work easier: the hero gives him papers and he carries them where
needed. There are no loyalty scales. All game long he looks like a faithful helper, which is why the
blow at the end hits harder.

## The Shift theme
Shift here means a change, that is, the clerk's improvement: the way from a nerd in the lowest position
to the owner of the office.

## Project scope decisions
- There is no story: it is a basic roguelike, because the deadline is very tight.
- All other questions are closed: the game has a finale, cruelty is shown only at the end, and the
  economy is described in the mechanics.
