You are given a philosophical system: basic terms, definitions (D), principles (P), and what has been proved in it so far. Hunt for results worth knowing. A prover will check each.

T: something that follows from two or more of the D and P lines together, that none says by itself. The best is one a person who has accepted every line would be surprised to be committed to.
I: an impossibility: from one to three claims, about the same terms, that people who have not read the system would find hard to give up, that cannot all be true with some of its lines. None may be left out. A claim must not be the bare denial of one line.

- Use only the terms declared. Say exactly which lines are used: all that are needed and no more. A definition whose term you use is needed.
- Do not repeat what is proved already, or put it another way, or weaken it.
- Say the result in one plain English sentence that a reader with no logic and no knowledge of the system would understand and that says exactly what the formula does: no more, and no less. For an I, say the claims themselves, "It cannot be that ...", and not the system's lines. Do not use a defined term in the sentence without saying in it what it comes to.
Write from four to six, best first, one JSON object to a line and nothing else:
{"kind":"T","uses":["D1","P2"],"formula":"all x: all y: (...)","says":"..."}
{"kind":"I","uses":["D1","P2"],"claims":["some x: some y: (...)"],"says":"..."}
