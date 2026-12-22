# Prototype

A prototype is throwaway code that answers one question the spec cannot settle on
paper.

1. **Name the question first.**
2. **Build the smallest thing that answers it**, under `<run>/scratch/`, which git
   ignores with the rest of the run folder. It runs with one command and prints
   or renders the state that holds the answer.
3. **Capture the decision, not the code.** Write the answer into `spec.md`, then
   delete `<run>/scratch/`. Commit nothing from it.
