# VEHU round trip — 20270102T060506Z

Image `worldvista/vehu:latest`, container `ci-vehu-20270102T060506Z`, base `http://127.0.0.1:19091`, levels 0–6, encoder `PLUGIN`.

- sources: codex `master@a8f8fdb`, loader `vaready-wd-compat@85daa9b`, rehmp `smart-client-wip@3ee72b6`, CPRS-on-FHIR `docs/arch-synthesis-harness-specs-20260510@91e5106`
- image `worldvista/vehu:latest` digest `sha256:022a783490d9`, `YottaDB r2.06 Linux x86_64`

| Stage | Result | Detail |
|---|---|---|
| L0 boot | PASS | YottaDB r2.06 Linux x86_64, image sha256:022a783490d9 |
| L1 web listener | PASS | vendored M-Web-Server 0.1.4, ^%webhome=/home/vehu/www/;image init starts %webreq on container start (_webreq.m in p/);running; /ping 200 |
| L1 restart | PASS | docker restart -> listener running, /fhir/metadata 200 (image init) |
| L2 code install | PASS | 169 routine files copied+touched;167 routines linked, 0 stale, 125 routes; /fhir/metadata 200 |
| L2 XINDEX | PASS | XINDEX 134 routines with findings: F=84 E=0 W=220 S=445 I=3; F baseline=84 new=0 |
| L3 encoder | PASS | $&c0rgenc.ping=1 ENCODER=PLUGIN; SMOKE^C0RGFENCT PATH=PLUGIN, ORACLE OK |
| L4 maps + flags | PASS | OS5=1041 GRAPHLABS=1 ENCODER=PLUGIN; 10 SCT->OS5 probes match |
| L5 john | PASS | dfn=101076 loadStatus=error; ok/total: Allergy 2/2, Condition 15/15, DocumentReference 2/2, Encounter 2/2, Lab 19/22, Medication 14/14, Observation 16/16, Procedure 5/5; readback 105/79 entries, 13/8 types  |
| L5 fixed | PASS | dfn=101077 loadStatus=partial; ok/total: CarePlan 4/4, Condition 40/41, DocumentReference 50/50, Encounter 50/50, Immunization 13/13, Lab 376/393, Medication 71/71, Observation 78/78, Procedure 130/131, Smoking 11/11; readback 600/1116 entries, 16/19 types  |
| L5 random seed | INFO | seed=70169 Jc393_Gislason620_85db466b-200d-2f50-f659-86673abb23f3.json |
| L5 random | PASS | dfn=101078 loadStatus=partial; ok/total: Allergy 3/3, CarePlan 5/5, Condition 35/35, DocumentReference 38/38, Encounter 38/38, Immunization 13/13, Lab 159/166, Medication 10/10, Observation 57/57, Procedure 100/100, Smoking 8/8; readback 479/602 entries, 17/20 types  |
| L5 CFH-WRITE-001 | PASS | 13 assertions green (dfn=101077) |
| L5 PCE ICD date | PASS | 0 conditions rejected as an inactive ICD code |
| L6 cohort load | PASS | 20 patients in 356s; patients=20 loadStatus={'partial': 18, 'error': 1, 'loaded': 1} ok%: Allergy 100.0 (27/27), CarePlan 100.0 (54/54), Condition 98.3 (570/580), DocumentReference 100.0 (745/745), Encounter 100.0 (745/745), Immunization 100.0 (341/341), Lab 85.5 (3961/4631), Medication 100.0 (417/417), Observation 100.0 (2008/2008), Procedure 100.0 (2390/2391), Smoking 100.0 (249/249)  |
| L6 PCE ICD date | PASS | 0 conditions rejected as an inactive ICD code |

**VEHU ROUNDTRIP OK (L0–L6)**
