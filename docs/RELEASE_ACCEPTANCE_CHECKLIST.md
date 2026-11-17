# Thakkirni — Release Acceptance & Approval Register

**Document status:** Active release gate  
**Last evidence review:** 2026-11-18  
**Applies to:** Android/iOS release candidates and bundled religious content  
**Current release decision:** **BLOCKED — not approved for public release**

This register converts release expectations into auditable acceptance criteria. A checkbox may be marked complete only when the named evidence exists in the repository or a linked CI/device-test record. A successful debug build is not a production approval.

## 1. Release decision rules

A release candidate may be labelled **technically validated** only when:
- CI tests and static analysis pass on the exact candidate commit.
- The Android release build (and iOS archive where iOS is supported) completes successfully.
- The produced artifact is retained and its SHA-256, version, build number, commit SHA, and build workflow are recorded.
- Required device and regression tests pass on the exact artifact.

A release candidate may be labelled **religious-content reviewed** only when:
- The exact bundled Quran, athkar, and hadith payloads are available for review.
- Each reviewer is a real, named, appropriately qualified human; qualification and review date are recorded.
- Source edition, exact reference, Arabic wording, narrator (where relevant), grading (where relevant), and any differences between narrations are checked.
- The review record identifies the exact content digest reviewed.

A release may be labelled **approved for public release** only when both technical and religious-content gates pass, privacy/legal requirements are satisfied, and the project owner records the final decision. Automated checks do not issue religious rulings or replace qualified review.

## 2. Current verified status (2026-11-18)

| Gate | Current evidence | Status |
|---|---|---|
| Flutter tests | CI run 44198446853 passed | PASS |
| Flutter static analysis | CI validation and Android build analysis steps passed | PASS |
| Hafs 20 font integrity | CI extraction/checksum verification passed | PASS |
| Quran text structure/hash | Prior audit evidence: 114 surahs, 6,236 ayahs, metadata 604 pages/30 juz; exact content digest checks pass in CI | TECHNICAL PASS |
| Quran qualified editorial approval | Manifest still has editor_reviewed=false; reviewer/qualification/date absent | BLOCKED |
| Athkar/hadith exact in-app Arabic payload | Review registry records missing payloads for six candidate entries | BLOCKED |
| Athkar/hadith qualified source review | Entries and batches still pending; generic reviewer placeholders and source-hash gaps remain | BLOCKED |
| Android debug APK | Build steps still in progress in runs 44198447218 and 44198447019 at last check; no APK artifact confirmed | IN PROGRESS |
| Physical-device QA | No signed device-test evidence recorded in this review | NOT STARTED / NOT EVIDENCED |
| Privacy, consent, export/delete, store materials | Must be evidenced before public release | OPEN |

CI references:
- Flutter content integration validation: https://github.com/mahmoued12h/thakkirni/actions/runs/44198446853
- Main Android APK build: https://github.com/mahmoued12h/thakkirni/actions/runs/44198447218
- Secondary Android debug build: https://github.com/mahmoued12h/thakkirni/actions/runs/44198447019
- Release readiness audit (blocked as intended while evidence is missing): https://github.com/mahmoued12h/thakkirni/actions/runs/44198447139

## 3. Required evidence and acceptance criteria

### A. Build and software quality
- [ ] CI test suite passes on the release-candidate commit.
- [ ] Static analysis passes with no blocking warnings/errors.
- [ ] Android release APK/AAB builds successfully; record artifact SHA-256 and size.
- [ ] iOS archive builds successfully if iOS is included in the release scope.
- [ ] Dependency lockfile is committed; dependency/security review is recorded.
- [ ] Database migrations are tested from every supported prior schema version.
- [ ] No crash or data-loss issue remains open in core user flows.

### B. Quran
- [ ] Exact production Quran asset and metadata are included in the release candidate.
- [ ] Raw-source and canonical-text SHA-256 values match the checked-in manifest.
- [ ] 114 surahs, 6,236 ayahs, verse numbering/order, and page/juz metadata are validated.
- [ ] Hafs script/font is verified on supported Android and iOS devices, including shaping, marks, ligatures, line wrapping, and page rendering.
- [ ] A qualified Quran reviewer records full-text review of the exact candidate digest, name, qualification, date, source edition, and findings.
- [ ] Owner's final Quran activation decision is recorded.
- **No one may set editorial approval fields merely to make CI pass.** Never alter Quran text to fix a mismatch; investigate the source and parser.

### C. Athkar, duas, and hadith
- [ ] Every item displayed in the app has an exact Arabic payload captured from the actual shipped database/assets.
- [ ] Every item has a traceable primary source, exact book/number/edition reference, and source digest or stable locator.
- [ ] Hadith narrator, grading, and variant wording are recorded per source; narrations are not silently merged.
- [ ] Dhikr repetition counts are distinguished from UI counter targets; no unsupported Sunnah attribution is implied.
- [ ] A qualified reviewer signs each content batch with real name, qualification, date, and reviewed payload digest.
- [ ] Institutional attribution (including Al-Azhar) is used only when an exact relevant official publication is recorded.
- [ ] Owner's final public-release decision is recorded after all findings are resolved.

### D. Functional and device QA
- [ ] Quran reading, search, bookmarks, saved position, and khatmah progress work offline.
- [ ] Athkar/tasbih counts persist correctly across app restart and day boundaries.
- [ ] Prayer calculations are checked against documented calculation method and representative locations/dates.
- [ ] Location is requested only in context; denial, unavailable GPS, and no-location mode are tested.
- [ ] Prayer notifications, reboot rescheduling, exact-alarm permission, time-zone changes, and daylight-saving behavior are tested on physical devices.
- [ ] Full-length adhan behavior is not advertised unless native platform implementation is actually verified; iOS notification sound limits are respected.
- [ ] Qibla sensor calibration, interference, missing sensors, and accuracy handling are tested.
- [ ] RTL/LTR, accessibility, font scaling, dark/light themes, and localization are tested.
- [ ] Backup/export/delete and privacy-consent flows are verified.

### E. Release operations
- [ ] Privacy policy and store disclosures match actual data collection and third-party services.
- [ ] All third-party text/audio/font licenses and attributions are recorded.
- [ ] Secrets are server-side; no client secret is embedded in the mobile package.
- [ ] Version, build number, changelog, support contact, and rollback plan are recorded.
- [ ] Final owner approval references the exact commit and artifact SHA-256.

## 4. Required reviewer record format

Use one record per reviewer and per exact batch. Do not use role descriptions or generic phrases as a person's name.

```json
{
  "reviewer_name": "Full name supplied by the reviewer",
  "reviewer_qualification": "Verifiable relevant qualification/role",
  "review_date": "YYYY-MM-DD",
  "reviewed_content_sha256": "64 lowercase hexadecimal characters",
  "scope": "Exact files, entries, and source editions reviewed",
  "findings": "Corrections or explicit no-correction finding",
  "decision": "approved | rejected | needs_changes"
}
```

The reviewer must supply and confirm their own identity and qualification. Do not fabricate these fields. Any content change after review invalidates the reviewed digest and requires review again.

## 5. Release state vocabulary

- **PASS:** objective automated or documented acceptance evidence exists.
- **IN PROGRESS:** a CI/device operation is actively running.
- **OPEN:** work/evidence is still required.
- **BLOCKED:** a mandatory prerequisite is absent or failed.
- **APPROVED:** may be used only after all applicable gates pass and the owner signs the exact candidate.

Current overall state remains **BLOCKED**. The debug APK workflow is not a store release, and a successful compile alone does not establish feature completeness or religious-content approval.

## 6. Change log

- 2026-11-18: Initial consolidated acceptance register created from the current CI runs, Quran integrity manifest, athkar review registry, and release audit findings.
