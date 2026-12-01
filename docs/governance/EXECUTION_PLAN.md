# AquaWild (HydroFauna) — v3.0 Living Wildlife Sanctuary Master Execution Plan

> **Execution Governance Rule**:
> - Hierarchy: **Stage → Phase → Subphase** (8 Stages, 16 Phases, 32 Subphases).
> - Complete **ONLY ONE Subphase at a time** following the 12-Step Mandatory Execution Protocol.
> - Live Status Tokens: `Not Started` | `In Progress` | `Blocked` | `Complete`.
> - After each Subphase: generate deliverables, run validation/tests, update this tracker, display overall completion % and telemetry summary, and **STOP** at the Approval Gate until explicit user approval.

---

## 0. AquaWild v3.0 Hierarchical Roadmap & Live Progress Tracker (8 Stages / 16 Phases / 32 Subphases)

> **Overall v3.0 Completion**: `100.0%` (**32 / 32 Subphases Complete**)
> **Active Milestone**: Stage 8 → Phase 8.2 → Subphase 8.2.2 (**Complete — AquaWild v3.0.0 Certified**) | **Release Tag**: `v3.0.0+300`

| Stage | Phase | Subphase | Deliverable / Verifiable Increment | Dependencies | Primary Risks | Status |
| :--- | :--- | :--- | :--- | :--- | :--- | :--- |
| **Stage 1: Complete App Audit, Triage & v3.0 Blueprint** | **Phase 1.1: Baseline Audit & Immediate Screenshot Defect Triage** | **Subphase 1.1.1** | Complete 14-Dimension App & Screenshot Audit Report (`docs/audit/AQUAWILD_V3_AUDIT_AND_GAP_ANALYSIS.md`), Wildlife Benchmark & v3.0 32-Subphase Hierarchical Roadmap | None | Scope creep without clear triage | ✅ **Complete** |
| Stage 1 | Phase 1.1 | **Subphase 1.1.2** | Hotfix P0 Screenshot Bugs: `InteractivePoolView` initial bounds clamping (fix top-left Ruby clip), `InteractivePourSheet` `32px` chip overflow & safe-area inset, `BiomeCompanionSelectorSheet` nav-bar overlap, and mobile AppBar subtitle contrast | 1.1.1 | Regression in desktop/foldable test suites | ✅ **Complete** |
| Stage 1 | **Phase 1.2: v3.0 Clean Architecture & Schema Blueprint** | **Subphase 1.2.1** | ADRs 010–014 for 6-Gait Wildlife Rig, Data-Driven 55-Species Registry, Smart Rotation Scheduler, Multi-Profile Family Mode & AR Spatial Bridge | 1.1.2 | Over-coupling vector painters to domain models | ✅ **Complete** |
| Stage 1 | Phase 1.2 | **Subphase 1.2.2** | Schema, Offline-First Monthly Rollup Storage & Cloud RLS Sync Contracts (History Rollups, Rotation Logs, Family Profiles, Challenges, AR Configs) | 1.2.1 | Slow multi-year JSON key lookups on web/mobile | ✅ **Complete** |
| **Stage 2: Lifelike Continuous Autonomous Wildlife & Sanctuary Pool** | **Phase 2.1: Multi-Gait Autonomous Locomotion & Curiosity Engine** | **Subphase 2.1.1** | Unified 6-Gait Locomotion Controller (`walking`, `flying`, `swimming`, `resting`, `observing`, `reacting`) with Autonomous Patrol, Natural Rest Pauses & Viewport-Responsive Anchoring | 1.2.1 | High-frequency ticker battery drain | ✅ **Complete** |
| Stage 2 | Phase 2.1 | **Subphase 2.1.2** | Smooth Tap/Click-to-Move Bezier Spline Interception, Hover Gaze Tracking, Petting/Wave Reactions & Zero-Allocation Spatial Obstacle Avoidance | 2.1.1 | Gesture conflict with overlays/cards | ✅ **Complete** |
| Stage 2 | **Phase 2.2: Organic Environmental Habitat Diorama & Coexistence** | **Subphase 2.2.1** | Replace Flat Mesh Caustics with Layered Natural Sanctuary Diorama (Lily Pads, Stepping Stones, Shoreline Flora, Daylight/Biome Sky Reflections, Depth Shadows) | 2.1.2 | Canvas overdraw > 8.3ms on mid-tier GPUs | ✅ **Complete** |
| Stage 2 | Phase 2.2 | **Subphase 2.2.2** | Multi-Creature Simultaneous Coexistence (Active Companion + Visiting Birds/Animals), Reduced-Motion Calm Choreography & 60/120 FPS Frame-Budget Certification | 2.2.1 | Vestibular discomfort without motion toggle | ✅ **Complete** |
| **Stage 3: 50+ Premium Wildlife & Exotic Birds Catalog** | **Phase 3.1: Storybook Vector Quality Overhaul** | **Subphase 3.1.1** | Overhaul Ruby the Red Panda Home Vessel (Remove Neck Cut, Cheek Line Artifacts, Jagged Ear Spikes; Organic Proportions & Luminous Translucent Fluid Interior) | 1.1.2, 2.2.2 | Visual mismatch across evolution tiers | ✅ **Complete** |
| Stage 3 | Phase 3.1 | **Subphase 3.1.2** | Redesign Core Roster in Storybook Reference Style (Bear in Cap, Rainbow Llama, Patterned Sea Turtle, Tiger in Cap, Mallard Duck in Beret, Capybara, Axolotl, Sea Otter, Arctic Fox, Penguin, Dolphin, Octopus, Snow Leopard) | 3.1.1 | Inconsistent stroke weights across species | ✅ **Complete** |
| Stage 3 | **Phase 3.2: 50+ Animals & Exotic Birds Expansion & Soundscapes** | **Subphase 3.2.1** | Data-Driven Composable Species Engine & Tier 1–2 Expansion to 35 Species (Introducing Exotic Birds: Scarlet Macaw, Toucan, Flamingo, Snowy Owl, Kingfisher, Peacock, Hummingbird, Puffin, Crowned Crane, Kakapo + Land/Marine Wildlife) | 3.1.2 | Monolithic painter bloat & bundle size growth | ✅ **Complete** |
| Stage 3 | Phase 3.2 | **Subphase 3.2.2** | Complete 55+ Wildlife & Bird Vector Rigs, Species Bio-Acoustic Soundscape Synthesis, Personality Accessories & All-Species Frame-Budget Regression Suite | 3.2.1 | Browser WebAudio / platform sound fallback failures | ✅ **Complete** |
| **Stage 4: Intelligent Wildlife Rotation & Collection Album** | **Phase 4.1: Smart Daily, Weekly, Seasonal & Rare Rotation Engine** | **Subphase 4.1.1** | Deterministic + Personalized Rotation Scheduler (Daily Featured Bird/Animal, Weekly Habitat Migration, Seasonal Events, Hydration Streak Affinity & Rare/Mythic Spawns) | 1.2.2, 3.2.2 | Unpredictable rotation resets across timezones | ✅ **Complete** |
| Stage 4 | Phase 4.1 | **Subphase 4.1.2** | Sanctuary Encounter Triggers (25%/50%/100% Hydration Milestones), Migration Forecast Strip & Rare Sighting Celebration Modal | 4.1.1 | Notification fatigue from frequent alerts | ✅ **Complete** |
| Stage 4 | **Phase 4.2: "You're Collecting Animals" Weekly Book & Field Guide** | **Subphase 4.2.1** | Signature Editorial Weekly Album Strip (*"You're collecting animals."* Mon–Sun Illustrated Row + Dotted Future Silhouettes per Reference Benchmark) | 3.1.2, 4.1.1 | Text/card overflow on narrow 320px viewports | ✅ **Complete** |
| Stage 4 | Phase 4.2 | **Subphase 4.2.2** | Interactive 55-Species Wildlife Almanac / Field Guide (Taxonomy, Native Map, Conservation Status, Ecological Diet Facts, Audio Calls & Discovery Stamps) | 4.2.1 | Heavy image/canvas list scroll jank | ✅ **Complete** |
| **Stage 5: Core Hydration UX, Fast Logging & Liquid Physics v3** | **Phase 5.1: Navigation Architecture & Above-the-Fold Fast Logging** | **Subphase 5.1.1** | Clean 4-Tab Adaptive IA (`Sanctuary`, `Collection`, `Insights`, `Studio`), Decluttered WCAG-Compliant Header & Zero-Scroll Mobile Vessel + Quick-Log Dock | 1.1.2, 4.2.1 | Loss of desktop 3-pane productivity density | ✅ **Complete** |
| Stage 5 | Phase 5.1 | **Subphase 5.1.2** | 1-Tap Beverage Shortcuts, Long-Press Vessel Continuous Pour, Redesigned Overflow-Free `InteractivePourSheet`, Favorites Pinning & Undo Toast | 5.1.1 | Accidental double-logs on touch screens | ✅ **Complete** |
| Stage 5 | **Phase 5.2: Luminous Liquid-Fill Shaders & Story Onboarding** | **Subphase 5.2.1** | Luminous Translucent Stratified Fluid Renderer (Cached Shader Gradients, Floating Yuzu/Ice/Leaf Particles, Smooth Neck-Free Contour Fill & Custom Meniscus) | 3.1.1, 5.1.2 | Fragment shader differences on Web vs Android Impeller | ✅ **Complete** |
| Stage 5 | Phase 5.2 | **Subphase 5.2.2** | Interactive Onboarding Calibration Flow (Weight/Activity/Climate Goal Setup, Companion Matchmaker) & Upgraded Circadian Smart Reminders Studio | 5.2.1 | Onboarding friction causing drop-off | ✅ **Complete** |
| **Stage 6: Multi-Horizon Insights, Challenges & Smart Coaching** | **Phase 6.1: Authentic Daily, Weekly, Monthly & Yearly Analytics** | **Subphase 6.1.1** | Persistent Historical Repository & Monthly Index Rollups (Replacing `_buildSimulatedWeek` Stubs with Authentic Multi-Year Storage & CSV/JSON Checksums) | 1.2.2 | Legacy `SharedPreferences` key migration bugs | ✅ **Complete** |
| Stage 6 | Phase 6.1 | **Subphase 6.1.2** | Interactive Analytics Suite: Daily Circadian Curve, Weekly Consistency Rings, Monthly Beverage & Caffeine Heatmaps, Yearly Milestones & Habit Streak Graph | 6.1.1 | Chart touch-tooltip accessibility gaps | ✅ **Complete** |
| Stage 6 | **Phase 6.2: Challenges, Streaks 2.0 & Proactive AI Coach** | **Subphase 6.2.1** | Rotating Daily/Weekly Hydration Challenges, Streak Recovery Quests, Wildlife Synergy Buffs & Habitat Restoration Milestones | 4.1.2, 6.1.2 | Overly punishing streak loss mechanics | ✅ **Complete** |
| Stage 6 | Phase 6.2 | **Subphase 6.2.2** | Proactive Context-Aware AI Hydration Coach (Morning Briefing, Workout Recovery Prompt, Beverage Swap Suggestions & Hardened Edge Fallback) | 6.1.2 | Stale recommendations or LLM latency | ✅ **Complete** |
| **Stage 7: Family Mode, Personalization & Ethical Monetization** | **Phase 7.1: Multi-Profile Family Sanctuary & Kid-Safe Mode** | **Subphase 7.1.1** | Multi-Profile Domain & Age-Adaptive Hydration Science (Kid/Teen/Adult/Senior Formulas), Profile Switcher & Guardian PIN Lock | 1.2.2, 5.2.2 | COPPA/GDPR-K minor data privacy exposure | ✅ **Complete** |
| Stage 7 | Phase 7.1 | **Subphase 7.1.2** | Shared Family Pond Cooperative Goals, Kid-Friendly Encouragement Mode & Safe Offline-First Child Telemetry Guardrails | 7.1.1 | Profile data cross-contamination in local cache | ✅ **Complete** |
| Stage 7 | **Phase 7.2: Adaptive Themes, Accessories & Value-First Pro** | **Subphase 7.2.1** | Persisted Adaptive Theme Engine (Daylight/Dawn/Night Biome Harmonies), Unlockable Companion Caps/Scarves & Custom Sensory Profiles | 3.1.2, 5.1.1 | Contrast failures across dynamic color themes | ✅ **Complete** |
| Stage 7 | Phase 7.2 | **Subphase 7.2.2** | Ethical Storefront v3 (`Collector's Pro`, `Family Sanctuary Plan`, Seasonal Bird Packs) & Cross-Platform Entitlement Verification Suite | 7.2.1 | Consumer UI accidentally exposing Admin God-Mode | ✅ **Complete** |
| **Stage 8: Future-Ready AR Habitats & Global Certification v3.0** | **Phase 8.1: Future-Ready AR Sanctuary Architecture** | **Subphase 8.1.1** | Platform-Agnostic AR Bridge (`ArSanctuaryBridge` Plane/Light/Anchor Contracts) + Interactive Camera/Gyro 2.5D Diorama Simulation Fallback | 2.2.2, 3.2.2 | Native AR SDK compilation breaks Web/Desktop targets | ✅ **Complete** |
| Stage 8 | Phase 8.1 | **Subphase 8.1.2** | In-App AR Habitat Preview Mode (Place Visiting Bird/Animal Beside Desk Glass with Tap-to-Interact & Safe Environmental Guardrails) | 8.1.1 | Web/Desktop missing camera permission fallbacks | ✅ **Complete** |
| Stage 8 | **Phase 8.2: WCAG 2.2 AA+, Performance, Security & Release v3.0** | **Subphase 8.2.1** | End-to-End Accessibility Certification (200% Text Scale, Keyboard Navigation, Contrast), Security/RLS Audit for Family & Admin Gate, and 60/120 FPS Frame-Budget Profiling | 7.2.2, 8.1.2 | Accumulated analyzer/test debt on final build | ✅ **Complete** |
| Stage 8 | Phase 8.2 | **Subphase 8.2.2** | 6-Platform Build Matrix Certification (`Android`, `iOS`, `Web`, `Windows`, `macOS`, `Linux`), Full CI Green Gate, Release Docs & `v3.0.0` Certification Tag | 8.2.1 | Platform-specific asset/shader compilation quirks | ✅ **Complete** |

---

## 1. Archive: v2.0.0 Production Certification Master Execution Plan (9 Stages — Completed)

> The prior v2.0.0 foundation (Stages 1–9, 28 Subphases + Post-Launch Plugins `10.1.1–10.1.3`) reached 100% completion (`323 / 323` tests passing, `0` analyzer issues, GitHub Actions CI green on `d92b132`).


| Stage | Phase | Subphase | Deliverable / Verifiable Increment | Severity Addressed | Status |
| :--- | :--- | :--- | :--- | :--- | :--- |
| **Stage 1: Discovery & Gap Analysis** | **Phase 1.1: End-to-End Visual, Functional & Architectural Audit** | **Subphase 1.1.1** | Full Codebase, Screenshot Evidence, Animation, Fluid Physics, Asset, UX/UI, Monetization, Notification & Admin Gap Analysis + 9-Stage Live Tracker Initialization | Critical / High | ✅ **Completed (Approved)** |
| Stage 1 | **Phase 1.2: Target Architecture & Technical Blueprint** | **Subphase 1.2.1** | Target Architecture Blueprint & ADRs 006–009 (Kinematic Red Panda Rig, Zero-Gap Wave Mesh, Monetization Entitlement Engine, Out-of-App Widgets & Admin Portal) | High | ✅ **Completed (Approved)** |
| Stage 1 | Phase 1.2 | **Subphase 1.2.2** | Database Schema & State Contract Specification for Subscriptions, IAPs, Notifications, Remote Config, Feature Flags & Admin Audit Logs | High | ✅ **Completed (Approved)** |
| **Stage 2: Red Panda Redesign & Interaction System** | **Phase 2.1: Anatomically Accurate Red Panda Asset & Natural Water Habitat** | **Subphase 2.1.1** | Remove Unrealistic Balloon/Swim-Tube & Soap-Bubble Circle Clutter; Build Anatomically Accurate Multi-Layered Red Panda (*Ailurus fulgens*) Vector Rig & Organic Water Caustics | Critical | ✅ **Completed (Approved)** |
| Stage 2 | Phase 2.1 | **Subphase 2.1.2** | Natural Idle Animation Rig: Breathing Chest Expansion, Blinking Eyelids, Multi-Joint Ringed Tail Wag, Ear Twitch, Cursor/Tap Eye Tracking & Expressive Reactions | Critical | ✅ **Completed (Approved)** |
| Stage 2 | **Phase 2.2: Tap/Click-to-Move Pathfinding & 60+ FPS Kinematic Physics** | **Subphase 2.2.1** | Tap/Click-to-Move Kinematic Controller with Anticipation Crouch, Smooth Pathfinding, Cubic Easing, Momentum Tilt, Wake Trail Ripples & Landing Bounce Animation | Critical | ✅ **Completed (Approved)** |
| Stage 2 | Phase 2.2 | **Subphase 2.2.2** | Interactive Launch/Habitat Integration, Pointer Hover Eye-Tracking, Reduced-Motion Fallback & 60/120 FPS Frame-Budget Verification | High | ✅ **Completed (Approved)** |
| **Stage 3: Fluid, Wave & Animation System** | **Phase 3.1: Zero-Gap Stratified Fluid Mesh & Interfacial Wave Solver** | **Subphase 3.1.1** | Eliminate Inter-Layer Fluid Gaps by Locking Each Upper Stratum's Base Contour to the Lower Stratum's Exact Wave Mesh while Preserving Crisp Interfacial Separation | Critical | ✅ **Completed (Approved)** |
| Stage 3 | Phase 3.1 | **Subphase 3.1.2** | Coupled Shallow-Water Wave Smoothness, Sub-Step Stability, Meniscus Refraction Highlights & Effervescent Bubble Layering | High | ✅ **Completed (Approved)** |
| Stage 3 | **Phase 3.2: Smooth Pour Transitions & Micro-Interaction Polish** | **Subphase 3.2.1** | Smooth Fill-Level Spring Interpolation, Pour Stream Ripple Excitation & Zero-Jank Transition Polish | High | ✅ **Completed (Approved)** |
| Stage 3 | Phase 3.2 | **Subphase 3.2.2** | Fluid Solver Unit, Golden & Performance Benchmark Verification (< 0.2ms/frame) | Medium | ✅ **Completed (Approved)** |
| **Stage 4: Animal Ecosystem & Asset Improvements** | **Phase 4.1: Red Panda Vessel & Primary Starter Companions Overhaul** | **Subphase 4.1.1** | Redesign Home Vessel Red Panda Silhouette & Anatomical Facial/Fur/Tail Overlay (Fix Blocky Cat Outline & Missing Eyes); Fix Dolphin/Octopus ID & Emoji Mismatch | Critical | ✅ **Completed (Approved)** |
| Stage 4 | Phase 4.1 | **Subphase 4.1.2** | Upgrade Capybara, Axolotl, Sea Otter & Andean Llama Vessels with Alpha-Layered Anatomical Contours, Blinking/Breathing Idle Cycles & Stylistic Consistency | High | ✅ **Completed (Approved)** |
| Stage 4 | **Phase 4.2: Apex Exotic Companions & Evolution Visual Effects** | **Subphase 4.2.1** | Upgrade Arctic Fox, Emperor Penguin, Bottlenose Dolphin, Blue-Ringed Octopus & Snow Leopard with Transparent Alpha Layers, Idle Animations & Interactive Reactions | High | ✅ **Completed (Approved)** |
| Stage 4 | Phase 4.2 | **Subphase 4.2.2** | High-Detail Companion Avatar Renderer in Selector Cards, Evolution Stage Aura Upgrades & 10-Animal Regression Suite | High | ✅ **Completed (Approved)** |
| **Stage 5: Monetization & Premium Features** | **Phase 5.1: Subscription, IAP, Unlock Packs & Entitlement Engine** | **Subphase 5.1.1** | Monetization Domain & State Engine (`MonetizationController`): Subscriptions (AquaWild Pro), IAPs, Animal Unlock Packs, Animation Packs & Seasonal Pass Framework | Critical | ✅ **Completed (Approved)** |
| Stage 5 | Phase 5.1 | **Subphase 5.1.2** | Premium Themes, Particle Visual Effects, Exclusive Achievements & Future Content Expansion Plugin Architecture | High | ✅ **Completed (Approved)** |
| Stage 5 | **Phase 5.2: Storefront UX, Instant Companion Unlocks & Receipt Validation** | **Subphase 5.2.1** | Glassmorphic Premium Storefront Modal, Dual Unlock Paths (XP or Instant Pro/Pack Unlock) in Companion Selector & Restore Purchases Flow | High | ✅ **Completed (Approved)** |
| Stage 5 | Phase 5.2 | **Subphase 5.2.2** | Monetization Entitlement Security, Offline Grace Period & Automated Test Suite | Medium | ✅ **Completed (Approved)** |
| **Stage 6: Notifications, Widgets & Engagement** | **Phase 6.1: Out-of-App Telemetry, Budget Engine & Rich Notifications** | **Subphase 6.1.1** | Out-of-App Hydration & Budget Telemetry Service: Water Consumed, Remaining Goal, Daily Hydration/Caffeine/Electrolyte Budget Left, Streaks, Achievements & Unlock Progress | Critical | ✅ **Completed (Approved)** |
| Stage 6 | Phase 6.1 | **Subphase 6.1.2** | Interactive Rich Notification Payload Generator & Actionable Quick-Log Notification Handlers (+250ml Water, Snooze, Goal Status) Without Opening App | High | ✅ **Completed (Approved)** |
| Stage 6 | **Phase 6.2: Native Home-Screen / Lock-Screen Widgets & Reactive AI Sync** | **Subphase 6.2.1** | Interactive Home Screen & Lock Screen Widget Preview Studio (Compact 2x2, Medium 4x2, Lock Screen Live Activity) + Native Widget Bridge Sync | High | ✅ **Completed (Approved)** |
| Stage 6 | Phase 6.2 | **Subphase 6.2.2** | Fix Reactive AI Hydration Coach Auto-Sync on Drink Log/Delete + Notification & Widget Test Suite | High | ✅ **Completed (Approved)** |
| **Stage 7: Admin App/Portal** | **Phase 7.1: Admin Command Engine, God-Mode & RBAC Security** | **Subphase 7.1.1** | Admin Domain & Controller (`AdminPortalController`): All-Features-Unlocked Toggle, User Directory, Content/Animal/Beverage CRUD, Feature Flags, Remote Config & Environment Switcher | Critical | ✅ **Completed (Approved)** |
| Stage 7 | Phase 7.1 | **Subphase 7.1.2** | Immutable Security Audit Trail Logger, Monetization Analytics Telemetry & Notification Broadcast Engine | High | ✅ **Completed (Approved)** |
| Stage 7 | **Phase 7.2: Multi-Module Admin Portal UI (`/admin`) & Supabase Admin Schema** | **Subphase 7.2.1** | Build Dedicated `/admin` Command Portal Screen (Overview KPIs, Users, Content Catalog, Monetization SKUs, Notifications, Flags/Env & Audit Log Tabs) | Critical | ✅ **Completed (Approved)** |
| Stage 7 | Phase 7.2 | **Subphase 7.2.2** | Supabase Admin Schema Migration, RLS Admin Policies & Full Admin Portal Integration Tests | High | ✅ **Completed (Approved)** |
| **Stage 8: Cross-Platform Certification** | **Phase 8.1: Viewport Layout Fixes, Foldables & Input Parity** | **Subphase 8.1.1** | Fix Desktop Top-Card Clipping (`1639 / 2500 ml`), Add Quick-Log Beverage Horizontal Scroll Controls/Scrollbar, and Certify Phone, Tablet, Foldable & 4K Desktop Breakpoints | High | ✅ **Completed (Approved)** |
| Stage 8 | Phase 8.1 | **Subphase 8.1.2** | Identical Visual, Pointer/Touch, Keyboard Shortcut & High-DPI Behavior Verification Across Android, iOS, Web, Windows, macOS & Linux | High | ✅ **Completed (Approved)** |
| Stage 8 | **Phase 8.2: WCAG 2.2 AA+ Accessibility & Performance Certification** | **Subphase 8.2.1** | Complete Screen Reader Semantics Tree Audit, Focus Traversal Order, 200% Text Scaling & Reduced-Motion Physics Certification | High | ✅ **Completed (Approved)** |
| Stage 8 | Phase 8.2 | **Subphase 8.2.2** | 60/120 FPS Raster Frame-Budget Profiling, Memory Leak Verification & Cross-Platform Golden/Widget Test Suite | High | ✅ **Completed (Approved)** |
| **Stage 9: Production Readiness & Release Certification** | **Phase 9.1: Security, Store Compliance & Final Certification** | **Subphase 9.1.1** | Full OWASP MASVS Security Audit, Dependency/Secret Scan, 100% Test Pass Verification & Zero-Warning Static Analysis Gate | Critical | ✅ **Completed (Approved)** |
| Stage 9 | Phase 9.1 | **Subphase 9.1.2** | Production Web/Multi-Platform Release Build, Store Release Checklist, Changelog & Git Tag `v2.0.0` Certification | High | ✅ **Completed (Approved)** |
| **Post-Launch: Content Expansions** | **Phase 10.1: Dynamic Ecosystem Expansions** | **Subphase 10.1.1** | Amazonian Rainforest Canopy Expansion Plugin (`aquawild.rainforest_canopy`), Sol the Golden Lion Tamarin (*Leontopithecus rosalia*), Bioluminescent Mangrove Biome, Golden Turmeric Elixir & Amazonian Expansion Pack SKU | High | ✅ **Completed (Approved)** |
| Post-Launch: Content Expansions | Phase 10.1 | **Subphase 10.1.2** | Serengeti Savanna Oasis Expansion Plugin (`aquawild.serengeti_oasis`), Zara the Reticulated Giraffe (*Giraffa camelopardalis*), Sunset Acacia Oasis Biome, Organic Rooibos & Hibiscus Infusion & Serengeti Savanna Expansion Pack SKU | High | ✅ **Completed (Approved)** |
| Post-Launch: Content Expansions | Phase 10.1 | **Subphase 10.1.3** | Nordic Glacial Fjord Expansion Plugin (`aquawild.nordic_fjord`), Finneas the Arctic Narwhal (*Monodon monoceros*), Glacial Fjord Sanctuary Biome, Nordic Lingonberry & Chaga Adaptogenic Elixir & Nordic Fjord Expansion Pack SKU | High | ✅ **Completed (Approved)** |

---

> 🎉 **MASTER EXECUTION PLAN STATUS**: **100% COMPLETED** across all 9 Stages, 18 Phases, and 28 Subphases + Post-Launch Content Expansions 10.1.1, 10.1.2 & 10.1.3!
> All automated tests passing (323/323, 100%), 0 analyzer warnings, 6-platform universal compilation certified, OWASP MASVS v2.0 certified, Git Tag `v2.0.0` created, Live server running at http://127.0.0.1:8088.

---

## 2. Subphase 1.1.1 — Comprehensive Discovery & Gap Analysis Report (Completed)

### 2.1 Visual & Functional Flaws Identified from Screenshots & Code Audit

1. **[CRITICAL-01] Launch Screen Unrealistic Balloon Floating & Soap-Bubble Clutter (`Screenshot 1: #/launch`)**
   - **Evidence**:
     - `lib/src/presentation/widgets/pool/pool_water_simulation_painter.dart` (lines 101–138): `_drawCaustics()` renders a uniform $36\text{px}$ grid of `addOval(Rect.fromCircle(...))` across the entire viewport, producing hundreds of repetitive white circle outlines that look like floating soap bubbles/balloons rather than organic water refraction caustics.
     - `lib/src/presentation/widgets/pool/floating_red_panda_painter.dart` (lines 110–127, 160–212): Renders the Red Panda inside an artificial coral/teal inflatable ring tube (`_drawSwimTubeBack`, `_drawSwimTubeFront`) bobbing vertically in place.
     - `lib/src/presentation/widgets/pool/interactive_pool_view.dart` (lines 92, 128–134, 164–182): Red Panda is hardcoded at `Offset(size.width / 2, size.height * 0.42)`. Tapping the canvas does not move the Red Panda; there is no tap/click-to-move pathfinding, no anticipation crouch, no momentum/easing, no landing animation, and no natural idle breathing, blinking, tail wagging, or eye tracking.

2. **[CRITICAL-02] Gaps Between Stratified Fluid Layers (`Screenshot 2: #/home`)**
   - **Evidence**:
     - `lib/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart` (lines 158–215): In `_drawStratifiedFluid()`, each layer `l` draws its bottom boundary as a flat horizontal line (`layerPath.moveTo(0, currentBaseY); ... layerPath.lineTo(size.width, currentBaseY);`), while layer `l - 1` directly below it draws its top boundary with a sinusoidal wave (`layerTopY + sway` where `sway = math.sin(...) * 2.5`). Whenever `sway > 0`, the lower layer dips below `currentBaseY`, leaving dark crescent background gaps between adjacent beverage layers!

3. **[CRITICAL-03] Anatomically Inaccurate Red Panda Home Vessel Silhouette & Missing Facial Features (`Screenshot 2: #/home`)**
   - **Evidence**:
     - `lib/src/presentation/widgets/animal_fluid/animal_silhouette_paths.dart` (lines 38–61): `_buildRedPandaPath()` uses sharp polygonal `lineTo` vertices (`lineTo(w * 0.28, h * 0.28)`, `lineTo(w * 0.22, h * 0.12)`), looking like a rigid geometric cat cutout.
     - `lib/src/presentation/widgets/animal_fluid/animal_fluid_vessel_painter.dart` (lines 528–556): `_drawRedPandaExteriorDetails()` draws two solid white circles on the ears (`drawCircle(Offset(w * 0.29, h * 0.17), w * 0.045)`), **zero eyes** (only two horizontal whisker lines that look like closed slits), and a dark `#212121` nose dot that disappears against the dark empty vessel background.

4. **[HIGH-04] Exotic Animal Ecosystem Consistency, Alpha Layering & ID Mismatch (`Screenshot 3: Companions Modal`)**
   - **Evidence**:
     - `lib/src/domain/models/exotic_animal.dart` (lines 48–51 vs 149–161): `avatarEmoji` checks `case 'pink_river_dolphin':` and `case 'bioluminescent_octopus':`, whereas the actual catalog IDs are `'bottlenose_dolphin'` and `'blue_ringed_octopus'`, causing both species to fall back to `'🐾'`.
     - All 10 exotic animals in `AnimalFluidVesselPainter` lack shared anatomical alpha-underlay shading, blinking/breathing idle life-cycles, eye tracking, and custom vector avatars in `BiomeCompanionSelectorSheet`.

5. **[CRITICAL-05] Missing Premium Monetization, Subscriptions, IAPs & Expansion Framework**
   - **Evidence**:
     - `lib/src/presentation/widgets/biomes/biome_companion_selector_sheet.dart` (lines 224–227): Locked companions display only static text `'🔒 ${animal.unlockXp} XP'` with no tap action, no subscription tier (`AquaWild Pro`), no IAP unlock packs, no premium themes/effects/animation packs, and no storefront or entitlement management system.

6. **[CRITICAL-06] Missing Out-of-App Notifications, Home/Lock Screen Widgets & Budget Left Telemetry**
   - **Evidence**:
     - `lib/src/core/services/smart_reminder_service.dart` only computes static circadian time slots. There is no rich notification payload or home-screen/lock-screen widget engine exposing water consumed, remaining goal, daily budget left (hydration/caffeine/electrolyte budget), streaks, achievements, unlock progress, and quick-log actions without opening the app.

7. **[CRITICAL-07] Missing Admin App / Command Portal (`/admin`)**
   - **Evidence**:
     - `lib/src/core/router/app_router.dart` only defines `/launch` and `/home`. There is no `/admin` portal with all features unlocked (God Mode) nor management modules for users, content catalog, analytics, monetization SKUs, notifications, remote configuration, feature flags, environment switching, or immutable audit logs.

8. **[HIGH-08] Stale AI Hydration Coach Telemetry & Desktop Layout Clipping (`Screenshot 2: #/home`)**
   - **Evidence**:
     - `lib/src/presentation/controllers/ai_coach_controller.dart` (lines 50–55): `AiCoachNotifier.build()` uses `ref.read(hydrationProvider)` once on startup and does not listen to `hydrationProvider` mutations, causing the right-hand AI Coach card to display `"You are currently at 0% of your target with 2500ml remaining"` even when the user is at `1639 / 2500 ml (66%)`.
     - `lib/src/presentation/screens/home/responsive_home_shell.dart`: In the desktop center pane, the top of `_buildNetHydrationCard` (`1639 / 2500 ml` and the `66%` circular progress ring) can clip at the top viewport edge, and the horizontal `Quick Log Beverage` strip cuts off the rightmost cards without scroll arrows or a visible desktop scrollbar.
