# Text selection experiment
- [x] Blocking first steps: inspect SDK symbols and simulator availability.
- [x] Independent workstreams: n/a, the experiment and runtime inspection depend on the same running app.
- [x] Shared mutable state: one standalone experiment, no concurrent writers.
- [x] Smallest safe decomposition: one owner, with a separate build script and no change to the existing app target.
- [ ] Verify cross-view selection and copied content.
- [ ] Determine the internal coordination mechanism beyond the visible view hierarchy.
