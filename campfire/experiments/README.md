# Experiments

Throwaway changes, applied to a built image to size an idea before writing it properly. Not for release.

`writer/` puts a lock file shared by all processes around SQLite writes (`PROTO_LOCK=1`) and moves checkpoints
to the jobs process (`PROTO_CHECKPOINT=1`).

```sh
podman build -t road-cruby-proto:1 campfire/experiments/writer
campfire/vm --apps road-cruby --routes post_message --rounds 2     # with ROAD_CRUBY_IMAGE and ROAD_CRUBY_BENCH_ENV set
```
