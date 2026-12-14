# PR/FAQ — [App Name] (DRAFT — fill the [brackets])

## Press release

**DNE launches [App Name]: log your whole day's food and workouts in one sentence**

*[City], [Launch date]* — Most people quit health tracking within two weeks because logging is tedious: search a food, pick a portion, repeat for every item, every meal. [App Name] removes that. Tap the mic and say *"Two rotis, dal and curd for lunch, then a 30-minute walk"* — in English, Hindi or Hinglish — and it's logged, with calories, in seconds.

[App Name] pulls steps, sleep, heart rate and workouts automatically from Apple Health and Health Connect, so any watch or band the user already owns just works. Users set their meal, gym and water schedule once; the app reminds them only when they haven't logged yet.

> "[Quote from Dharni on why DNE built this.]"

> "[Quote from a beta user: before vs after.]"

[App Name] is available on iOS and Android. [Pricing].

## External FAQ

**Who is it for?** [Primary customer — e.g. urban Indians 25–45 who have tried and abandoned calorie apps.]
**Does it work with my watch?** Yes, if it syncs to Apple Health (iPhone) or Health Connect (Android) — that covers Apple Watch, Garmin, Samsung, Fitbit, Amazfit, Noise and most others.
**Does it understand Indian food?** Yes. The food database includes Indian dishes, and you can speak in Hindi or Hinglish.
**Is my voice recorded?** Audio is converted to text and deleted immediately. Only the text log is kept.
**Is this medical advice?** No. It's a tracking and habit tool.
**What does it cost?** [Free tier / Premium.]

## Internal FAQ

**Why will we win against HealthifyMe / MyFitnessPal / Apple Health?** One-sentence multi-item voice logging in Hinglish, plus schedule-aware reminders that disappear once you've logged. [Validate with 10 user interviews.]

**Success metric (v1):** [D30 retention ≥ X%], [≥ Y% of meals logged by voice], [parser eval ≥ 90%].

**Biggest risks**
1. HealthKit / Health Connect sync reliability across devices → spike first, week 2.
2. Parser accuracy on messy Hinglish → 50-utterance eval set, CI gate at 90%.
3. Calorie trust → food DB values only; unknowns flagged, never invented.
4. Store review (HealthKit rules, Play Health Connect declaration) → budget 2 weeks.

**Unit cost:** Groq STT + parse per log ≈ [measure in beta]. Rate limit: 10/min, 150/day per user.

**Compliance:** DPDP Act (India), PIPEDA (Canada). Explicit consent, encryption at rest, export/delete account. Groq named as a processor in the privacy policy.

**Out of scope for v1:** direct device SDKs, AI coaching or diet plans, social features, medical record uploads, web app.

**Team / timeline:** [Owners, milestones.]
