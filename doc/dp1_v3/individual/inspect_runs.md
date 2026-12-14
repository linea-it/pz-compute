# Inspect DP1 v3 jobs

Set the run root, then recover the latest job for each stage from its ledger:

```bash
export PZ_DP1_ROOT=${PZ_DP1_ROOT:-$PZ_RUN_ROOT/dp1-v3}

stage1=$PZ_DP1_ROOT/fzboost/stage1
train_job=$(tail -n 1 "$stage1/submitted-job-ids.tsv" | cut -f3)

stage2=$PZ_DP1_ROOT/fzboost/stage2
estimate_job=$(tail -n 1 "$stage2/submitted-job-ids.tsv" | cut -f3)

stage3=$PZ_DP1_ROOT/fzboost/stage3
IFS=$'\t' read -r submitted algorithm hats_job run_tag < \
  <(tail -n 1 "$stage3/submitted-job-ids.tsv")
```

Use `squeue -j JOBID` while active and `sacct -j JOBID --units=G
--format=JobID%24,State,ExitCode,Elapsed,TotalCPU,AllocCPUS,MaxRSS,ReqMem` after
completion. Logs live below each stage's `log/` directory.

Validate each stage after its job leaves the queue. Load the corresponding
[environment](../setup.md) for each command.

```bash
cd "$PZ_COMPUTE_DIR"
"$PZ_PY" doc/dp1_v3/scripts/validate-model.py
"$PZ_PY" doc/dp1_v3/scripts/validate-stage2.py
"$PZ_PY" doc/dp1_v3/scripts/validate-hats.py
```

For Stage 3, require the driver marker to contain zero:

```bash
cat "$stage3/log/driver-$run_tag/driver-exit-code.txt"
```

The generic retained profiling commands are documented in
[`../../slurm_profile.md`](../../slurm_profile.md). Stage 3 worker IDs can be
recovered with:

```bash
doc/dp1_v3/scripts/collect-hats-worker-job-ids.sh \
  "$stage3/benchmark/$run_tag" "$stage3/log/dask-$run_tag"
```
