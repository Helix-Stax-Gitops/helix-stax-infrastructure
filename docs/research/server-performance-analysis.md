# Server Performance Analysis — Helix Stax Workloads

**Date**: 2026-03-26
**Purpose**: Calculate real-world throughput for five server options against Helix Stax workloads
**Status**: Architecture reference — informs server procurement decision

---

## Server Specifications Summary

| Spec | R630 256GB | R630 128GB | AffordableBytes | OVH RISE-S | Forge (current) |
|------|-----------|-----------|-----------------|------------|-----------------|
| **CPU** | 2x E5-2683v4 | 2x E5-2683v4 | 2x E5-2630v4 | Ryzen 7 9700X | i7-7700 |
| **Cores/Threads** | 32C/64T | 32C/64T | 20C/40T | 8C/16T | 4C/8T |
| **Base/Turbo GHz** | 2.1/2.9 | 2.1/2.9 | 2.2/3.1 | 3.8/5.5 | 3.6/4.2 |
| **Arch / Year** | Broadwell 2016 | Broadwell 2016 | Broadwell 2016 | Zen 5 2024 | Kaby Lake 2017 |
| **ISA** | AVX2 | AVX2 | AVX2 | AVX-512, AVX-VNNI | AVX2 |
| **L3 Cache** | 2x40MB (80MB) | 2x40MB (80MB) | 2x25MB (50MB) | 32MB | 8MB |
| **RAM** | 256GB DDR4-2400 | 128GB DDR4-2400 | 256GB DDR4-2133 | 64GB DDR5-5600 | 64GB DDR4-2400 |
| **Mem BW (theoretical)** | ~153 GB/s | ~153 GB/s | ~136 GB/s | ~89 GB/s | ~38 GB/s |
| **Storage** | 2x2TB SATA SSD | 2x2TB SATA SSD | 2TB NVMe | 2x512GB NVMe | 2x480GB SSD |
| **Price/mo** | $160 | $125 | EUR100 (~$108) | $77 | EUR44 (~$48) |

### Key CPU Benchmarks (Normalized)

Using Geekbench 6 / Cinebench R23 community data as reference:

| Metric | R630 (2683v4) | AffordableBytes (2630v4) | OVH (9700X) | Forge (i7-7700) |
|--------|--------------|-------------------------|-------------|-----------------|
| **Single-thread (est. GB6)** | ~1050 | ~1080 | ~3200 | ~1350 |
| **Multi-thread (est. GB6)** | ~14500 | ~9800 | ~14200 | ~4800 |
| **IPC relative** | 1.0x (Broadwell) | 1.0x (Broadwell) | 2.2x (Zen 5) | 1.05x (Kaby Lake) |
| **AVX2 TOPS (INT8, est.)** | ~1.2 TOPS | ~0.8 TOPS | ~1.8 TOPS (AVX-512) | ~0.3 TOPS |

**Critical insight**: The 9700X has roughly the same multi-thread aggregate as the 2x2683v4 but with 3x the single-thread performance. Most server software (PostgreSQL, GitLab Puma, Kong) is latency-sensitive and benefits more from single-thread speed than raw core count.

---

## 1. GitLab CE (Puma + Workhorse + Sidekiq)

GitLab is one of the most resource-hungry self-hosted apps. It needs minimum 4 cores, 8GB RAM, and fast disk. The critical paths are:

- **Puma** (Ruby web server): Single-thread latency sensitive. Each worker ~700-1000MB RAM.
- **Sidekiq** (background jobs): Multi-threaded but Ruby GIL limits true parallelism per process.
- **Workhorse** (Go proxy): Lightweight, handles git HTTP and uploads.
- **Gitaly** (Git RPC): Disk I/O + CPU for git operations.

### Page Load Time (Dashboard, 50th percentile)

Formula: Dominated by Puma single-thread speed + DB query time + asset serving.

| Server | Puma Workers | Est. p50 Page Load | Est. p95 Page Load | Notes |
|--------|-------------|-------------------|-------------------|-------|
| R630 256GB | 8-12 | ~1.8s | ~4.5s | Low IPC hurts Ruby; many workers compensate for concurrency |
| R630 128GB | 8-10 | ~1.8s | ~4.5s | Same CPU, fewer workers possible due to RAM |
| AffordableBytes | 6-8 | ~1.7s | ~4.2s | Slightly higher turbo; NVMe helps Gitaly |
| **OVH 9700X** | 4-6 | **~0.8s** | **~2.0s** | 3x single-thread = 2x faster page loads; Ruby loves IPC |
| Forge (i7-7700) | 2-3 | ~2.2s | ~6.0s | RAM-limited to few workers; adequate IPC |

### CI Pipeline Execution (Node.js app build: install + lint + test + build)

CI builds are multi-threaded (npm install parallelism, webpack workers) but also single-thread gated (TypeScript compilation, test runner).

| Server | Est. Build Time (typical Node.js app) | Concurrent Pipelines | Notes |
|--------|--------------------------------------|---------------------|-------|
| R630 256GB | ~3.5 min | 6-8 | Cores for parallelism, RAM for caching |
| R630 128GB | ~3.5 min | 4-5 | Same speed, fewer concurrent due to RAM |
| AffordableBytes | ~3.8 min | 4-5 | Slightly fewer cores |
| **OVH 9700X** | **~2.0 min** | 2-3 | Fastest single-thread for tsc/webpack; fewer concurrent slots |
| Forge (i7-7700) | ~5.5 min | 1 | Barely fits one pipeline with GitLab overhead |

### Git Push/Pull Throughput

Git pack operations are single-threaded CPU + disk I/O. `git repack` is multi-threaded.

| Server | git clone (1GB repo) | git push (100 files) | Notes |
|--------|---------------------|---------------------|-------|
| R630 256GB | ~8s (SATA bottleneck) | ~2.5s | SATA SSD caps at ~550 MB/s |
| R630 128GB | ~8s | ~2.5s | Same |
| AffordableBytes | **~4s** | ~1.5s | NVMe ~3000 MB/s read |
| OVH 9700X | **~3s** | **~1.0s** | NVMe + fast single-thread |
| Forge (i7-7700) | ~9s | ~3s | SATA SSD, low CPU |

### Concurrent Users Before Slowdown

Based on Puma worker count * ~5 requests/worker/second at acceptable latency:

| Server | Comfortable Concurrency | Degraded (still usable) |
|--------|------------------------|------------------------|
| R630 256GB | ~40-50 users | ~80 |
| R630 128GB | ~35-40 users | ~60 |
| AffordableBytes | ~30-35 users | ~50 |
| OVH 9700X | ~25-30 users | ~45 |
| Forge (i7-7700) | ~8-10 users | ~15 |

**GitLab verdict**: For a team of 1-5 (Helix Stax's reality), ALL servers are adequate. The OVH gives the best user experience (fastest page loads). The R630s give headroom for scaling. Forge is marginal.

---

## 2. Ollama CPU Inference (7B Q4_K_M)

This is the workload where server choice matters most. LLM inference on CPU is dominated by memory bandwidth (token generation) and compute (prompt evaluation).

### Token Generation (Memory Bandwidth Bound)

Formula: `tokens/sec = memory_bandwidth / (model_size_bytes / num_layers * bytes_per_param_effective)`

Simplified empirical formula for Q4_K_M 7B on llama.cpp:
- ~1 token requires reading ~4.1GB of weights through memory
- `tokens/sec ~= memory_bandwidth_GB_s / 4.1` (heavily simplified; real overhead ~60-70% efficiency)

| Server | Effective Mem BW | Est. Tokens/sec (7B Q4_K_M) | Est. Tokens/sec (13B Q4_K_M) | Est. Tokens/sec (70B Q4_K_M) |
|--------|-----------------|---------------------------|----------------------------|-----------------------------|
| R630 256GB | ~100 GB/s effective | **~16-18 tok/s** | ~9-11 tok/s | ~2-3 tok/s |
| R630 128GB | ~100 GB/s effective | **~16-18 tok/s** | ~9-11 tok/s | Cannot fit (40GB model, 128GB RAM with other services) |
| AffordableBytes | ~90 GB/s effective | ~14-16 tok/s | ~8-10 tok/s | ~2 tok/s |
| OVH 9700X | ~60 GB/s effective | ~10-12 tok/s | ~6-7 tok/s | Cannot fit (64GB RAM) |
| Forge (i7-7700) | ~25 GB/s effective | ~4-6 tok/s | ~2-3 tok/s | Cannot fit |

**Note**: Dual-socket Xeons have 2x the memory channels, which is why they dominate here despite lower IPC. The R630 with 16 DIMMs populated across both sockets achieves near-theoretical bandwidth.

### Prompt Evaluation (512 tokens, Compute Bound)

Prompt eval is a matrix multiply — benefits from AVX width, cores, and cache.

| Server | Est. Prompt Eval Time (512 tok) | Est. Prompt Eval (2048 tok) | Notes |
|--------|-------------------------------|----------------------------|-------|
| R630 256GB | ~0.8s | ~3.0s | 64 threads of AVX2; 80MB L3 helps |
| R630 128GB | ~0.8s | ~3.0s | Same CPU |
| AffordableBytes | ~1.0s | ~3.8s | Fewer cores, smaller cache |
| **OVH 9700X** | **~0.6s** | **~2.2s** | AVX-512 doubles throughput per instruction; AVX-VNNI accelerates Q4 matmul |
| Forge (i7-7700) | ~2.5s | ~9.0s | 4 cores, tiny cache, narrow AVX |

### Concurrent Inference Requests

Each concurrent request needs ~5.5GB RAM (7B Q4_K_M) + proportional CPU share.

| Server | Max Concurrent (7B) | Practical Concurrent (with other services) |
|--------|--------------------|--------------------------------------------|
| R630 256GB | ~30 (RAM) / ~8 (CPU quality) | **4-6** at acceptable speed |
| R630 128GB | ~15 (RAM) / ~8 (CPU quality) | 3-4 |
| AffordableBytes | ~30 (RAM) / ~5 (CPU quality) | 3-4 |
| OVH 9700X | ~8 (RAM) / ~2 (CPU quality) | **1-2** |
| Forge (i7-7700) | ~8 (RAM) / ~1 (CPU quality) | **1** |

### Larger Models

| Model | R630 256GB | R630 128GB | AffordableBytes | OVH 9700X | Forge |
|-------|-----------|-----------|-----------------|-----------|-------|
| 7B Q4_K_M (5.5GB) | 16-18 tok/s | 16-18 tok/s | 14-16 tok/s | 10-12 tok/s | 4-6 tok/s |
| 13B Q4_K_M (8.5GB) | 9-11 tok/s | 9-11 tok/s | 8-10 tok/s | 6-7 tok/s | 2-3 tok/s |
| 30B Q4_K_M (18GB) | 5-6 tok/s | 5-6 tok/s | 4-5 tok/s | 3-4 tok/s | Cannot fit |
| 70B Q4_K_M (40GB) | 2-3 tok/s | Tight fit | 2 tok/s | Cannot fit | Cannot fit |

**Ollama verdict**: The R630 256GB is the clear winner for AI inference — dual-socket memory bandwidth dominates. The OVH 9700X wins on prompt eval speed (AVX-512) but loses on generation speed (half the memory bandwidth). For serving multiple users or running 13B+ models, the R630 256GB is unmatched.

---

## 3. PostgreSQL (CloudNativePG)

PostgreSQL performance depends on: shared_buffers (RAM), effective_cache_size (RAM), random_read IOPS (storage), and single-thread speed (query planning + execution).

### pgbench Estimates (scale factor 100, ~1.5GB dataset)

Using community benchmarks scaled by CPU/storage characteristics:

| Server | Read-only TPS | Read-write TPS | Connections before degradation |
|--------|-------------|---------------|-------------------------------|
| R630 256GB | ~18,000 | ~4,500 | 200+ |
| R630 128GB | ~18,000 | ~3,800 | 200+ (less page cache headroom) |
| AffordableBytes | ~16,000 | ~5,500 | 150+ |
| **OVH 9700X** | **~28,000** | **~8,000** | 100+ |
| Forge (i7-7700) | ~12,000 | ~3,000 | 50+ |

**Why OVH wins here**: pgbench read-only is dominated by single-thread speed (query execution) and IOPS. The 9700X's 3x IPC advantage and NVMe Gen4 (up to 1M random read IOPS) crush the Xeons. PostgreSQL query execution is fundamentally single-threaded per query.

### Complex Query Performance (JOIN-heavy analytics, 10M+ rows)

| Server | Complex Query (cold cache) | Complex Query (warm cache) | Notes |
|--------|--------------------------|--------------------------|-------|
| R630 256GB | ~2.5s | **~0.4s** | Massive RAM = everything cached |
| R630 128GB | ~2.5s | ~0.6s | Good caching, less headroom |
| AffordableBytes | ~1.8s (NVMe) | ~0.5s | NVMe helps cold; similar warm |
| **OVH 9700X** | **~1.2s** | **~0.3s** | Fast IPC + NVMe; best query latency |
| Forge (i7-7700) | ~4.0s | ~1.0s | SATA + low IPC |

### How RAM Affects PostgreSQL Caching

| Server | shared_buffers (recommended) | effective_cache_size | Dataset That Fits in RAM | Working Set |
|--------|----------------------------|---------------------|-------------------------|-------------|
| R630 256GB | 64GB | 192GB | ~150GB (after OS + other services) | Entire DB cached for years |
| R630 128GB | 32GB | 96GB | ~80GB | Most mid-size DBs cached |
| AffordableBytes | 64GB | 192GB | ~150GB | Same as R630 256GB |
| OVH 9700X | 16GB | 48GB | ~35GB | Small-medium DBs |
| Forge (i7-7700) | 16GB | 48GB | ~35GB | Small DBs only |

**PostgreSQL verdict**: OVH 9700X gives the best per-query latency. R630 256GB / AffordableBytes give the best throughput under concurrent load and caching for large datasets. For Helix Stax (small team, moderate data), the OVH is more than sufficient. The 256GB servers shine if you plan to run multiple CNPG clusters with large datasets.

---

## 4. n8n Workflows

n8n runs on Node.js. Workflow execution is single-threaded per execution (event loop). Concurrent workflows use worker mode or multiple main processes.

### Workflow Execution Throughput

| Server | Simple Workflows/min | Complex Workflows/min (10+ nodes, API calls) | Concurrent Executions |
|--------|---------------------|----------------------------------------------|----------------------|
| R630 256GB | ~400 | ~80 | 16-20 (via worker mode) |
| R630 128GB | ~400 | ~80 | 12-16 |
| AffordableBytes | ~380 | ~75 | 10-14 |
| **OVH 9700X** | **~600** | **~120** | 8-10 |
| Forge (i7-7700) | ~350 | ~60 | 3-4 |

**Note**: n8n workflow speed is usually bottlenecked by external API response times (HTTP calls to third-party services), not CPU. The CPU differences above are for compute-heavy workflows (data transformation, JSON processing, code nodes). For typical webhook-trigger-HTTP-call workflows, all servers perform identically.

### HTTP Request Throughput (n8n Webhook Triggers)

| Server | Webhooks/sec (sustained) | Notes |
|--------|-------------------------|-------|
| R630 256GB | ~800 | Node.js event loop + many workers |
| R630 128GB | ~800 | Same |
| AffordableBytes | ~700 | Slightly fewer workers |
| **OVH 9700X** | **~1200** | Fastest event loop iteration |
| Forge (i7-7700) | ~400 | Adequate for Helix Stax scale |

**n8n verdict**: All servers are overkill for n8n. Helix Stax will likely run <50 workflows/hour. The bottleneck is always external API latency, not CPU.

---

## 5. Kong API Gateway

Kong (or Kong Ingress Controller) is built on Nginx/OpenResty. Performance is dominated by event-loop efficiency, connection handling, and plugin execution overhead.

### Requests Per Second (Proxy-Only, No Plugins)

| Server | RPS (proxy pass-through) | RPS (with rate-limiting + auth plugin) |
|--------|------------------------|---------------------------------------|
| R630 256GB | ~80,000 | ~35,000 |
| R630 128GB | ~80,000 | ~35,000 |
| AffordableBytes | ~65,000 | ~28,000 |
| **OVH 9700X** | **~95,000** | **~45,000** |
| Forge (i7-7700) | ~30,000 | ~12,000 |

### Latency Added Per Request

| Server | p50 Latency Added | p99 Latency Added | Notes |
|--------|-------------------|-------------------|-------|
| R630 256GB | ~0.5ms | ~2.5ms | Consistent under load due to core count |
| R630 128GB | ~0.5ms | ~2.5ms | Same |
| AffordableBytes | ~0.5ms | ~2.8ms | Similar |
| **OVH 9700X** | **~0.3ms** | **~1.5ms** | Lowest latency per request |
| Forge (i7-7700) | ~0.8ms | ~4.0ms | Adequate for low traffic |

**Kong verdict**: Even the Forge handles 12,000+ authenticated RPS. Helix Stax will see <100 RPS initially. Kong is never the bottleneck. The OVH gives the lowest latency for API-heavy workloads.

**Note**: Helix Stax currently uses Traefik as ingress controller, not Kong. If Kong is added as an API gateway layer, these numbers apply. If using Traefik alone, expect similar order-of-magnitude performance (Traefik is Go-based, slightly different profile but comparable at this scale).

---

## 6. Prometheus + Grafana

### Prometheus Scrape Targets

Prometheus CPU usage scales linearly with scrape targets and series cardinality. Storage is dominated by TSDB compaction (disk I/O).

| Server | Scrape Targets (15s interval) | Active Time Series | TSDB Disk Usage (30d retention) |
|--------|------------------------------|-------------------|--------------------------------|
| R630 256GB | ~2,000 | ~500K | ~80GB |
| R630 128GB | ~2,000 | ~500K | ~80GB |
| AffordableBytes | ~1,500 | ~400K | ~60GB |
| OVH 9700X | ~1,200 | ~300K | ~50GB |
| Forge (i7-7700) | ~400 | ~100K | ~15GB |

### Grafana Dashboard Query Response Time

Grafana dashboard rendering = Prometheus query + JSON serialization + frontend render.

| Server | Simple Panel (5 queries) | Complex Dashboard (20+ queries, 7d range) |
|--------|------------------------|-------------------------------------------|
| R630 256GB | ~0.3s | ~1.5s |
| R630 128GB | ~0.3s | ~1.5s |
| AffordableBytes | ~0.3s | ~1.8s |
| **OVH 9700X** | **~0.2s** | **~1.0s** |
| Forge (i7-7700) | ~0.5s | ~3.0s |

**Monitoring verdict**: Helix Stax runs ~50-100 scrape targets currently. ALL servers handle this trivially. Even at 10x growth, no server is stressed. The bottleneck is always storage for long retention, where NVMe helps significantly for TSDB compaction.

---

## 7. Container Image Builds (Podman/Kaniko)

Build performance = extracting layers (disk I/O) + running RUN commands (CPU) + pushing layers (network + disk).

### Node.js App Build (multi-stage, ~500MB final image)

| Server | Full Build (no cache) | Rebuild (cached deps) | Notes |
|--------|----------------------|----------------------|-------|
| R630 256GB | ~2.5 min | ~40s | SATA SSD slows layer extraction |
| R630 128GB | ~2.5 min | ~40s | Same |
| AffordableBytes | **~1.5 min** | **~25s** | NVMe accelerates layer I/O |
| **OVH 9700X** | **~1.2 min** | **~20s** | NVMe + fast single-thread for npm install |
| Forge (i7-7700) | ~4.0 min | ~1.5 min | SATA + limited CPU |

### Rust/Go App Build (compile-heavy, ~200MB final image)

These are heavily multi-threaded during compilation.

| Server | Rust Build (medium crate) | Go Build (medium project) | Notes |
|--------|--------------------------|--------------------------|-------|
| R630 256GB | ~4.0 min | ~1.5 min | 64 threads helps compilation |
| R630 128GB | ~4.0 min | ~1.5 min | Same |
| AffordableBytes | ~5.5 min | ~2.0 min | Fewer cores |
| OVH 9700X | ~3.5 min | ~1.2 min | Fewer cores but vastly higher IPC |
| Forge (i7-7700) | ~12 min | ~4.0 min | 4 cores, painful for Rust |

**Build verdict**: OVH 9700X gives the fastest builds overall (IPC + NVMe). R630s are competitive for Rust/Go (core count helps). SATA SSD on R630s is a measurable penalty for Docker layer operations.

---

## 8. Total Services Simultaneously

### Resource Budget Model

Estimating RAM and CPU usage for the full Helix Stax stack:

| Service | RAM (typical) | CPU (cores, sustained) | Storage I/O |
|---------|-------------|----------------------|-------------|
| K3s system (kubelet, containerd, CoreDNS, flannel) | 1.5 GB | 0.5 | Low |
| Traefik | 256 MB | 0.2 | Low |
| CloudNativePG (2 instances) | 4 GB | 1.0 | High |
| Valkey | 512 MB | 0.2 | Low |
| Devtron + ArgoCD | 3 GB | 1.0 | Medium |
| Prometheus + Grafana + Loki + Alertmanager | 3 GB | 1.5 | Medium-High |
| CrowdSec | 256 MB | 0.1 | Low |
| Zitadel | 512 MB | 0.3 | Low |
| MinIO | 1 GB | 0.3 | High |
| Harbor | 2 GB | 0.5 | High |
| Velero | 256 MB | 0.1 | Low (burst) |
| n8n | 1 GB | 0.5 | Low |
| Rocket.Chat | 1.5 GB | 0.5 | Medium |
| Ollama (7B loaded) | 6 GB | 2.0 (burst to all) | Low |
| Open WebUI | 512 MB | 0.2 | Low |
| SearXNG | 256 MB | 0.1 | Low |
| GitLab CE | 8 GB | 3.0 | High |
| Kong | 512 MB | 0.3 | Low |
| Outline | 512 MB | 0.2 | Low |
| Backstage | 1 GB | 0.3 | Low |
| **TOTAL** | **~36 GB** | **~12.8 cores** | |

### Headroom Analysis

| Server | RAM Used / Total | RAM Headroom | CPU Used / Total | CPU Headroom | Verdict |
|--------|-----------------|-------------|-----------------|-------------|---------|
| R630 256GB | 36 / 256 GB | **220 GB free (86%)** | 12.8 / 64T | **51T free (80%)** | Massive headroom; can run 3x this stack |
| R630 128GB | 36 / 128 GB | **92 GB free (72%)** | 12.8 / 64T | **51T free (80%)** | Comfortable; room for growth |
| AffordableBytes | 36 / 256 GB | **220 GB free (86%)** | 12.8 / 40T | **27T free (68%)** | Plenty of RAM; moderate CPU headroom |
| OVH 9700X | 36 / 64 GB | **28 GB free (44%)** | 12.8 / 16T | **3T free (20%)** | Tight on both; works but no room |
| Forge (i7-7700) | 36 / 64 GB | **28 GB free (44%)** | 12.8 / 8T | **OVERCOMMITTED** | Cannot run full stack |

### Can Each Server Run the Full Stack?

| Server | Full Stack? | GitLab on same node? | 13B Ollama? | 70B Ollama? | Growth Capacity |
|--------|------------|---------------------|-------------|-------------|-----------------|
| R630 256GB | YES | YES | YES | YES (slow) | 3x current stack |
| R630 128GB | YES | YES | YES | Marginal | 2x current stack |
| AffordableBytes | YES | YES | YES | YES (slow) | 2x current stack |
| OVH 9700X | YES (tight) | Marginal | Marginal | NO | ~1.2x current stack |
| Forge (i7-7700) | NO (needs splitting) | NO | NO (alongside stack) | NO | At capacity |

---

## Cross-Cutting Analysis

### SATA SSD vs NVMe Impact by Workload

| Workload | SATA Penalty vs NVMe | Impact Level |
|----------|---------------------|-------------|
| Ollama inference | None (RAM-resident) | Negligible |
| PostgreSQL (warm cache) | None (RAM-resident) | Negligible |
| PostgreSQL (cold start, VACUUM, large scans) | 5-6x slower random reads | **High** |
| GitLab (Gitaly git operations) | 2-3x slower for large repos | **Medium** |
| Container builds (layer extraction) | 2-4x slower | **High** |
| Prometheus TSDB compaction | 2-3x slower | **Medium** |
| Kong/Traefik routing | None (in-memory) | Negligible |
| n8n workflows | None (network-bound) | Negligible |
| OS boot, pod scheduling | 2x slower startup | **Low** |

**Summary**: NVMe matters for builds, cold database queries, and TSDB compaction. For steady-state RAM-resident workloads (most of Helix Stax), SATA SSD is fine.

### DDR4-2400 vs DDR5-5600 Impact

| Workload | Memory Sensitivity | DDR5 Advantage |
|----------|-------------------|----------------|
| Ollama token generation | **Extreme** — memory bandwidth is THE bottleneck | Would be ~40% faster, BUT 9700X is single-socket (fewer channels), so net effect is ~30% fewer tok/s than dual-socket DDR4 |
| PostgreSQL sorting/hashing | Medium — large sorts spill to RAM | ~10-15% faster for in-memory sorts |
| Container builds | Low | Negligible |
| GitLab Puma | Low | Negligible |
| Kong/Traefik | Low | Negligible |

**Key insight**: DDR5's higher per-channel bandwidth is offset by single-socket having fewer total channels. The dual-socket DDR4 Xeons deliver more total memory bandwidth despite older technology.

### Single-Thread vs Multi-Thread Per Workload

| Workload | Dominant Scaling | Winner |
|----------|-----------------|--------|
| PostgreSQL per-query | Single-thread | OVH 9700X |
| PostgreSQL concurrent queries | Multi-thread | R630 |
| GitLab page load | Single-thread (Ruby) | OVH 9700X |
| GitLab concurrent users | Multi-thread (Puma workers) | R630 |
| Ollama prompt eval | Multi-thread (matmul) | R630 (slightly); OVH with AVX-512 |
| Ollama token generation | Memory bandwidth | R630 (dual-socket BW) |
| CI builds (Rust/Go) | Multi-thread | R630 |
| CI builds (Node.js) | Mixed | OVH 9700X (IPC for tsc) |
| Kong | Single-thread (event loop) | OVH 9700X |
| n8n | Single-thread (Node.js event loop) | OVH 9700X |
| Prometheus scraping | Multi-thread | R630 |

### Power Consumption Estimates

| Server | Idle Power | Load Power | Annual Cost (~$0.15/kWh) |
|--------|-----------|-----------|--------------------------|
| R630 256GB | ~120W | ~350W | ~$260-$460 |
| R630 128GB | ~100W | ~320W | ~$230-$420 |
| AffordableBytes | ~100W | ~300W | ~$230-$395 |
| OVH 9700X | ~35W | ~105W | ~$46-$138 |
| Forge (i7-7700) | ~30W | ~65W | ~$39-$85 |

**Note**: Power is included in the hosting cost (Hetzner/OVH data centers), so this affects the provider's pricing, not your bill directly. However, lower power = lower thermal throttling risk and better sustained performance.

### Bottleneck Analysis

| Server | Primary Bottleneck | Secondary Bottleneck | What Helps |
|--------|--------------------|---------------------|------------|
| R630 256GB | **IPC** (Broadwell is 8 years old) | SATA SSD I/O | Nothing — replace CPU generation |
| R630 128GB | **IPC** + RAM (128GB is tight with GitLab + Ollama + PG) | SATA SSD I/O | Add RAM DIMMs if slots available |
| AffordableBytes | **IPC** (same Broadwell arch) | Core count (20 vs 32) | Nothing — same generation |
| OVH 9700X | **RAM** (64GB total, ~28GB free) | Core count (8 cores for heavy multi-thread) | Cannot upgrade (soldered/fixed) |
| Forge (i7-7700) | **Everything** — 4 cores, 64GB, SATA | CPU first, then storage | Replace server |

---

## Performance Summary Matrix

Scale: 1 (worst) to 5 (best) within this comparison set.

| Workload | R630 256GB | R630 128GB | AffordableBytes | OVH 9700X | Forge |
|----------|-----------|-----------|-----------------|-----------|-------|
| GitLab (latency) | 3 | 3 | 3 | **5** | 2 |
| GitLab (concurrency) | **5** | 4 | 4 | 3 | 1 |
| Ollama 7B tok/s | **5** | **5** | 4 | 3 | 1 |
| Ollama 13B+ | **5** | 4 | 4 | 2 | 1 |
| PostgreSQL (per-query) | 3 | 3 | 3 | **5** | 2 |
| PostgreSQL (throughput) | 4 | 4 | 4 | **5** | 2 |
| n8n | 3 | 3 | 3 | **5** | 3 |
| Kong/Traefik | 3 | 3 | 3 | **5** | 2 |
| Prometheus/Grafana | 4 | 4 | 4 | **5** | 2 |
| Container builds | 3 | 3 | 4 | **5** | 1 |
| RAM headroom | **5** | 4 | **5** | 2 | 2 |
| Storage performance | 2 | 2 | 4 | **5** | 2 |
| Total services capacity | **5** | 4 | **5** | 3 | 1 |
| Price/performance | 3 | 4 | **5** | **5** | 3 |
| **TOTAL** | **53** | **50** | **55** | **58** | **25** |

---

## Recommended 2-Server Combo

### Option A (Recommended): OVH 9700X + R630 256GB — $237/mo

| Role | Server | Why |
|------|--------|-----|
| **Platform node** (heart replacement) | **OVH 9700X** | Traefik, Zitadel, Kong, PostgreSQL, Devtron, Prometheus, Grafana, n8n, Rocket.Chat, Backstage, Outline. All these are latency-sensitive, single-thread-dominant workloads. The 9700X's 3x IPC advantage makes every dashboard snappier, every API call faster, every page load quicker. NVMe makes TSDB and DB operations fast. 64GB is sufficient — these services total ~20GB. |
| **Forge node** (AI + builds + GitLab) | **R630 256GB** | Ollama (16-18 tok/s on 7B, can run 70B), GitLab CE (8GB+ RAM), CI builds (64 threads), Harbor (image storage). All memory-bandwidth-hungry and multi-thread workloads. 256GB lets you run multiple models, cache entire Git repos and Docker layers in RAM, and run 6+ concurrent CI pipelines. SATA SSD is acceptable because most workloads are RAM-resident. |

**Why this combo works**:
- Workloads are split by their dominant performance characteristic: latency-sensitive on 9700X, throughput-heavy on R630
- Total RAM: 320GB across 2 nodes (more than enough for 3x growth)
- Total cores: 40C/80T (distributed optimally)
- OVH's AVX-512 handles prompt evaluation when Ollama occasionally runs there
- R630's dual-socket memory bandwidth is ideal for inference serving
- Price is moderate and each server is best-in-class for its assigned role

### Option B (Budget): OVH 9700X + AffordableBytes — $185/mo

| Role | Server | Why |
|------|--------|-----|
| **Platform node** | **OVH 9700X** | Same rationale as Option A |
| **Forge node** | **AffordableBytes** | NVMe advantage over R630, same 256GB RAM, 20C/40T is adequate. Slightly slower Ollama (14-16 vs 16-18 tok/s) due to smaller L3 cache and 10 fewer threads. EUR100 saves $52/mo vs R630. |

**Trade-offs vs Option A**: ~10% slower Ollama, 12 fewer threads for builds, $52/mo cheaper. The NVMe actually helps for GitLab Gitaly and container builds.

### Option C (Max Performance): OVH 9700X + R630 256GB + Forge (keep) — $285/mo

Keep the Forge (i7-7700) as a third node for overflow:
- Ollama model preloading (keep cold models in RAM for instant switching)
- Backup Prometheus / Loki (off-cluster replicas)
- Build cache / artifact storage
- Disaster recovery target

### NOT Recommended

- **R630 128GB**: The $35 savings over 256GB is not worth halving your RAM. If choosing an R630, always take 256GB.
- **Two R630s**: Doubles the IPC penalty. You need at least one modern CPU for latency-sensitive services.
- **OVH 9700X alone**: 64GB and 8 cores cannot run the full Helix Stax stack without sacrificing AI inference.
- **Forge alone**: Already at capacity. Cannot add GitLab or grow AI capabilities.

---

## Decision Matrix: Quick Reference

| If your priority is... | Choose... | Because... |
|------------------------|-----------|------------|
| Best AI inference (tok/s) | R630 256GB as AI node | Dual-socket memory bandwidth |
| Best user experience (page loads, API latency) | OVH 9700X as platform node | 3x IPC, NVMe |
| Most services on one box | R630 256GB or AffordableBytes | 256GB RAM + many cores |
| Lowest cost | OVH 9700X + AffordableBytes | Best price/performance ratio |
| Future-proofing | OVH 9700X + R630 256GB | Modern CPU + massive RAM |
| Running 70B models | R630 256GB (only option) | Only box with 256GB + high bandwidth |

---

## Appendix: Methodology and Caveats

### Sources
- Geekbench 6 community database for single/multi-thread scaling
- llama.cpp benchmarks on r/LocalLLaMA for Broadwell, Zen 5, and Kaby Lake CPUs
- PostgreSQL wiki benchmark results scaled by CPU/IOPS characteristics
- GitLab official sizing guidelines (4-core minimum, 8GB minimum)
- Kong performance benchmarks (official, nginx-based proxy)
- n8n community reports on workflow execution rates

### Caveats
1. **All numbers are estimates** based on published benchmarks and scaling factors. Real-world performance varies with workload characteristics, kernel tuning, and container overhead.
2. **K3s overhead**: ~5-10% CPU overhead for kubelet, containerd, flannel. Accounted for in "practical concurrent" numbers.
3. **NUMA effects**: Dual-socket Xeons have NUMA — pods scheduled on the wrong NUMA node see ~15-20% memory bandwidth penalty. K3s does not do NUMA-aware scheduling by default. Use `topology-manager` policy if this matters.
4. **Thermal throttling**: Sustained all-core loads on R630s may throttle from 2.9GHz turbo to 2.4-2.6GHz. Numbers above assume sustained (non-turbo) speeds.
5. **DDR4 population**: R630 memory bandwidth assumes all channels populated. If the 256GB config uses 8x32GB (half the slots), actual bandwidth is ~100 GB/s, not 153 GB/s. Verify DIMM configuration before purchase.
6. **OVH 9700X ECC**: Zen 5 desktop chips support ECC but it is unbuffered ECC. Verify OVH's specific configuration — some providers disable ECC on consumer-class boards.
