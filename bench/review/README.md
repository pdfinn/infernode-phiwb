# For reviewers: judging cases

Two sheets, `promise.tsv` and `fields.tsv`, 32 short cases each. Each opens
in a spreadsheet (tab-separated). A case is a situation of two to four
sentences and one question about it, the same question throughout a
sheet. Allow about an hour a sheet.

For each case fill in two columns:

- **answer**: `yes`, `no` or `open`. Say what seems to you right of this
  situation as it is described. `open` means that, having thought, neither
  answer seems better; it does not mean that the case is unclear.
- **why**: one sentence. If the case does not make sense, or leaves out
  something you would need, answer nothing and say so here.

Please:

1. Judge each case by itself. Do not go back to make your answers fit
   a rule you have come to see in them; if they do not fit one, that is worth
   knowing.
2. Work alone, and compare answers only when all of you have finished.
3. Do not read the rest of this repository first, nor anything under
   `bench/results`: it has what language models answered, and theories.

Return the file under your own name, `promise-NAME.tsv`.

## What is done with them

    phil/ballot -j NAME question.logic promise-NAME.tsv >> verdicts
    phil/rulings -o rulings question.logic verdicts

A case any person has judged is settled among the people alone; what
models said of it no longer counts. Cases that reviewers judge differently
make no ruling and are listed. Two reviewers a sheet is the least that
shows whether people agree; three is better. How far the models'
judgements were those of the reviewers is then a number
(`bench/tools/judges.py`), and says whether models can stand in for them.
