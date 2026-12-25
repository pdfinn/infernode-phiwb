You are given a word, a system someone built for it, and cases put to three people who had not seen it, with what each said. On some they all agree. On others they part, or say it depends on what is meant. Suppose they part because the word does the work of two ideas, which mostly go together and in some cases come apart: where both hold everyone says yes, where neither holds everyone says no, and where one holds without the other people part.
Find the two. Do not take them from what the people say the word may mean; they are guessing too. Look at which cases they part over and what those share. Each idea must be one that a person could care about for its own sake, and it must be clear why people would want one word for both.
Build a system in which the two are defined terms named one(...) and other(...), each of the same individuals as the word itself in the system given, in the same order. You may keep, change or drop what is in the system given. Principles must say something about how the two stand to each other.
Say in a line for each
# one: what the first idea is, in a sentence, and what it is for
# other: the same for the second
# apart: the sort of case where they come apart
In all else keep to this:

Write one statement to a line, fields separated by a TAB, and nothing else:
atom<TAB>name(x,y)<TAB>what it stands for
D1<TAB>-<TAB>all x: all y: (name(x,y) <-> (...))
P1<TAB>-<TAB>formula
# why P1: why someone should accept it, and who would deny it, in a sentence
# title: a few words

- Declare every term as an atom, of one or two individuals. From three to seven are basic: they have no definition. What a basic term stands for must be so plain that two people who disagree about everything in the subject would agree whether it holds in a case, and must not use any term you define, or a word that means the same.
- A basic term says one thing, in at most thirty words with at most two "or"s. If you need a list, either there is one thing its parts share, and that is your term, or the list belongs in a definition where it can be seen.
- From two to five terms are defined, each once, by a D line: the term alone on the left of <->, and on the right only basic terms and terms defined on earlier lines. The words of its atom line say what it is meant to capture.
- P lines, from two to five, are principles: claims that could be false, not definitions in disguise. Each must be needed. Together they must be able to be true, of a world where something of interest happens.
- Two defined terms must not come to the same thing, unless that is a discovery you want proved; and none may be always true or never true.
- Prefer few terms that do much. Formulas use ! & | -> <-> all x: some x: and parentheses. A "some" inside an "all" is allowed where the point needs it, once or twice at most. Names are lower case letters, digits and _.
