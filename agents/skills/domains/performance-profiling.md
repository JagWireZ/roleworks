<!-- crew-skill
owner: builder
stacks: any
-->

# Profile a performance change

Scope: measure the same workload before and after a performance change and
report the numbers. Not in scope: claiming a speedup from reasoning alone, or
optimizing without a stated metric and workload.
Owner role: Builder.

## Inputs

- The metric (latency, throughput, memory, startup) and the workload that
  exercises it.
- A repeatable benchmark command on the project's stack, and the machine's
  relevant version/hardware.
- A baseline commit or unmodified tree.

## Steps

1. Write the metric and workload down before measuring. One metric per claim.

2. Measure the baseline several times and record the spread:

   ```bash
   for i in 1 2 3; do <benchmark command>; done
   ```

3. Profile to find the bottleneck; name the file and cause in one sentence.
   An optimization aimed somewhere the profile does not point is a guess.

4. Make the change inside the declared paths, then rerun the identical
   command, workload and environment.

5. Report before/after numbers, the command, environment and variance in
   `build-report.md`. If the difference is inside the noise, say there was no
   measured improvement rather than rounding in your favor.

6. Run the gate:

   ```bash
   ./scripts/verify.sh; echo "exit=$?"
   ```

## Done when

- Before and after measurements come from the same command and workload, quoted.
- The report names the metric, environment, variance and measured delta — or
  states no measurable change.
- `./scripts/verify.sh` exits `0`.
