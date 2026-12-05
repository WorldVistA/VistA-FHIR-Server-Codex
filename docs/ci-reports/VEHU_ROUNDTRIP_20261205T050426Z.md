# VEHU round trip — 20261205T050426Z

Image `worldvista/vehu:latest`, container `ci-vehu-20261205T050426Z`, base `http://127.0.0.1:19091`, levels 0–6, encoder `PLUGIN`.

- sources: codex `master@935ef4e`, loader `vaready-wd-compat@85daa9b`, rehmp `refactoring-ehmp@16c1f8e`, CPRS-on-FHIR `docs/arch-synthesis-harness-specs-20260510@49afbf9`
- image `worldvista/vehu:latest` digest `sha256:022a783490d9`, `YottaDB r2.06 Linux x86_64`

| Stage | Result | Detail |
|---|---|---|
| L0 cleanup | INFO | removed previous lane container(s): ci-vehu-20261204T050530Z  |
| L0 boot | PASS | YottaDB r2.06 Linux x86_64, image sha256:022a783490d9 |
| L1 web listener | PASS | vendored M-Web-Server 0.1.4, ^%webhome=/home/vehu/www/;image init starts %webreq on container start (_webreq.m in p/);running; /ping 200 |
| L1 restart | PASS | docker restart -> listener running, /fhir/metadata 200 (image init) |
| L2 code install | PASS | 166 routine files copied+touched;164 routines linked, 0 stale, 124 routes; /fhir/metadata 200 |
| L2 XINDEX | FAIL | XINDEX 131 routines with findings: F=84 E=0 W=220 S=442 I=3; F baseline=83 new=1   NEW F x1: SYNWEBRG | EN | F | Reference to routine '^C0AWEB'. That isn't in this UCI.  |
| L3 encoder | PASS | $&c0rgenc.ping=1 ENCODER=PLUGIN; SMOKE^C0RGFENCT PATH=PLUGIN, ORACLE OK |
| L4 maps + flags | PASS | OS5=1041 GRAPHLABS=1 ENCODER=PLUGIN; 10 SCT->OS5 probes match |
| L5 john | PASS | dfn=101076 loadStatus=error; ok/total: Allergy 2/2, Condition 15/15, DocumentReference 2/2, Encounter 2/2, Lab 19/22, Medication 14/14, Observation 16/16, Procedure 5/5; readback 105/79 entries, 13/8 types  |
| L5 fixed | PASS | dfn=101077 loadStatus=partial; ok/total: CarePlan 2/2, Condition 41/41, DocumentReference 29/29, Encounter 29/29, Immunization 12/12, Lab 151/155, Medication 25/25, Observation 84/84, Procedure 122/122, Smoking 12/12; readback 444/642 entries, 17/19 types  |
| L5 random seed | INFO | seed=47303 Lisa683_Kina737_Walter473_6a0bce31-9867-ebfc-4848-24d30ce0b53e.json |
| L5 random | PASS | dfn=101078 loadStatus=partial; ok/total: CarePlan 4/4, Condition 37/38, DocumentReference 35/35, Encounter 35/35, Immunization 14/14, Lab 244/254, Medication 32/32, Observation 73/73, Procedure 97/97, Smoking 10/10; readback 524/762 entries, 16/19 types  |
| L5 CFH-WRITE-001 | PASS | 13 assertions green (dfn=101077) |
| L5 PCE ICD date | PASS | 0 conditions rejected as an inactive ICD code |
| L6 cohort load | PASS | 20 patients in 341s; patients=20 loadStatus={'partial': 18, 'error': 1, 'loaded': 1} ok%: Allergy 100.0 (27/27), CarePlan 100.0 (54/54), Condition 98.3 (570/580), DocumentReference 100.0 (745/745), Encounter 100.0 (745/745), Immunization 100.0 (341/341), Lab 85.3 (3952/4631), Medication 100.0 (417/417), Observation 100.0 (2008/2008), Procedure 100.0 (2390/2391), Smoking 100.0 (249/249)  |
| L6 PCE ICD date | PASS | 0 conditions rejected as an inactive ICD code |

**VEHU ROUNDTRIP FAILED**
