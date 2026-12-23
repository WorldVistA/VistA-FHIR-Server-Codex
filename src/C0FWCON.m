C0FWCON ; VEHU/Codex - C0FW condition writeback adapter ;May 09, 2026
 ;;0.1;C0FHIR PROJECT;;May 09, 2026
 ;
 Q
 ;
LOAD(ROOT,IEN,RIEN,RETURN) ; File one FHIR Condition on an existing visit
 N ADDPL,DFN,FMDT,ICD,MSG,PKG,PROB,PROBDATA,RET,SCT,SCTDES,USER,VISIT,ZZERR,ZZERDESC
 I $G(ROOT)="" D ERR(ROOT,IEN,RIEN,"Missing graph root",.RETURN) Q
 S DFN=+$O(@ROOT@("SPO",IEN,"DFN",""))
 I DFN<1 D ERR(ROOT,IEN,RIEN,"No DFN linked to graph row",.RETURN) Q
 I $G(@ROOT@(IEN,"json","entry",RIEN,"resource","resourceType"))'="Condition" D ERR(ROOT,IEN,RIEN,"Resource is not Condition",.RETURN) Q
 I $$CAND(ROOT,IEN,RIEN) D SKIP(ROOT,IEN,RIEN,"Candidate reminder Condition is note evidence only; no V POV/problem filing attempted.",.RETURN) Q
 S FMDT=$$FMDT(ROOT,IEN,RIEN)
 S ICD=$$RESICD(ROOT,IEN,RIEN,FMDT)
 I ICD<1 D  Q
 . I $$NOSDX(ROOT,IEN,RIEN) D SKIP(ROOT,IEN,RIEN,"Non-diagnosis Condition retained in fhir-intake (situation/finding, no ICD).",.RETURN) Q
 . S MSG="Condition has no ICD-10/ICD-9 diagnosis resolvable from codings (ICD or SNOMED CT to ICD-10 map)."
 . D ERR(ROOT,IEN,RIEN,MSG,.RETURN)
 S ADDPL=$$ADDPL(ROOT,IEN,RIEN)
 S USER=$$USER^C0FWENC()
 S VISIT=$$VISIT(ROOT,IEN,RIEN)
 I VISIT<1 D  Q
 . I 'ADDPL D ERR(ROOT,IEN,RIEN,"Condition has no resolved encounter visit pointer",.RETURN) Q
 . I FMDT<1 S FMDT=$$NOW^XLFDT
 . D PROBONLY(ROOT,IEN,RIEN,DFN,ICD,FMDT,USER,.RETURN)
 I FMDT<1 S FMDT=+$P($G(^AUPNVSIT(VISIT,0)),"^")
 I FMDT<1 D ERR(ROOT,IEN,RIEN,"Missing Condition onset and visit date",.RETURN) Q
 S PROB=$$PROB(DFN,ICD,FMDT)
 I PROB>0 D  Q
 . S ADDPL=0
 . S @ROOT@(IEN,"load","Condition",RIEN,"problemListStatus")="skipped"
 . S @ROOT@(IEN,"load","Condition",RIEN,"problemListMessage")="Problem already exists on patient problem list"
 . S @ROOT@(IEN,"load","Condition",RIEN,"problemIen")=PROB
 . S SCT=$$SCT(ROOT,IEN,RIEN),SCTDES=$$SCTDES(ROOT,IEN,RIEN)
 . I SCT'="" D SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,.RETURN)
 . I $$HASPOV(VISIT,ICD) D LOADED(ROOT,IEN,RIEN,VISIT,ICD,ADDPL,"Condition skipped; existing Problem List and V POV rows reused",.RETURN) Q
 . S RET=$$ADDPOV(.MSG,DFN,VISIT,ICD,$$NARR(ICD,ROOT,IEN,RIEN),FMDT,USER)
 . I RET<1 D ERR(ROOT,IEN,RIEN,MSG,.RETURN) Q
 . D LOADED(ROOT,IEN,RIEN,VISIT,ICD,ADDPL,"Condition filed as V POV; existing Problem List row reused",.RETURN)
 S PKG=$$FIND1^DIC(9.4,,"","PCE")
 I PKG<1 S PKG=$$FIND1^DIC(9.4,,"","?")
 K PROBDATA,ZZERR,ZZERDESC
 S PROBDATA("ENCOUNTER",1,"PATIENT")=DFN
 S PROBDATA("ENCOUNTER",1,"ENC D/T")=+$P($G(^AUPNVSIT(VISIT,0)),"^")
 S PROBDATA("ENCOUNTER",1,"HOS LOC")=+$P($G(^AUPNVSIT(VISIT,0)),"^",22)
 S PROBDATA("ENCOUNTER",1,"SERVICE CATEGORY")=$$SERCAT(VISIT,FMDT)
 S PROBDATA("DX/PL",1,"PL ADD")=ADDPL
 S PROBDATA("DX/PL",1,"PL ONSET DATE")=FMDT\1
 S PROBDATA("DX/PL",1,"DIAGNOSIS")=ICD
 S PROBDATA("DX/PL",1,"NARRATIVE")=$$NARR(ICD,ROOT,IEN,RIEN)
 S PROBDATA("DX/PL",1,"SERVICE CATEGORY")=$$SERCAT(VISIT,FMDT)
 S PROBDATA("DX/PL",1,"PRIMARY")=$$PRIMARY(VISIT,ICD)
 S PROBDATA("DX/PL",1,"ENC PROVIDER")=USER
 S PROBDATA("DX/PL",1,"PL ACTIVE")=$$ACTIVE(ROOT,IEN,RIEN)
 ; Resolved Conditions carry their abatement date (PXAIPL -> PROBLEM RESOLVED).
 I $$RESDT(ROOT,IEN,RIEN)>0 S PROBDATA("DX/PL",1,"PL RESOLVED DATE")=$$RESDT(ROOT,IEN,RIEN)\1
 S DUZ=USER
 I $G(DUZ("AG"))="" S DUZ("AG")="V"
 I +$G(DUZ(2))<1 S DUZ(2)=$$DIV^C0FWCTX()
 D IO^C0FWCTX
 I $$RPMS^C0FWENC() D RPMSLOAD(ROOT,IEN,RIEN,DFN,VISIT,ICD,FMDT,USER,ADDPL,.RETURN) Q
 D POVDT(.PROBDATA,VISIT,ICD)
 D LOG(ROOT,IEN,RIEN,"Calling DATA2PCE^PXAI to add/update condition")
 D LOGARR(ROOT,IEN,RIEN,"PROBDATA",.PROBDATA)
 S RET=$$DATA2PCE^PXAI("PROBDATA",PKG,"C0FW WRITEBACK",.VISIT,USER,"",.ZZERR,"",.ZZERDESC)
 D LOG(ROOT,IEN,RIEN,"Return from DATA2PCE was: "_$G(RET)_"^"_$G(VISIT))
 D LOGPCE(ROOT,IEN,RIEN,.ZZERR,.ZZERDESC)
 I +$G(RET)'=1,+$G(RET)'=-5,'$$HASPOV(VISIT,ICD) D ERR(ROOT,IEN,RIEN,$$ERRMSG(RET,.ZZERR,.ZZERDESC),.RETURN) Q
 S SCT=$$SCT(ROOT,IEN,RIEN),SCTDES=$$SCTDES(ROOT,IEN,RIEN)
 I PROB<1 S PROB=$$PROB(DFN,ICD,FMDT)
 I PROB>0,SCT'="" D SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,.RETURN)
 D LOADED(ROOT,IEN,RIEN,VISIT,ICD,ADDPL,$S(+$G(RET)'=1:"Condition filed through DATA2PCE with warnings",1:"Condition filed through DATA2PCE"),.RETURN)
 I +$G(RET)'=1 S @ROOT@(IEN,"load","Condition",RIEN,"warning")=$$WARNMSG(RET,.ZZERR,.ZZERDESC)
 Q
 ;
RPMSLOAD(ROOT,IEN,RIEN,DFN,VISIT,ICD,FMDT,USER,ADDPL,RETURN) ; File RPMS Condition through authorized PCC APIs
 N MSG,PROB,RET,SCT,SCTDES
 S SCT=$$SCT(ROOT,IEN,RIEN),SCTDES=$$SCTDES(ROOT,IEN,RIEN)
 I ADDPL D  Q:$G(MSG)'=""
 . S PROB=$$ADDPROB(.MSG,DFN,ICD,$$NARR(ICD,ROOT,IEN,RIEN),FMDT,USER,SCT,SCTDES,$$ACTIVE(ROOT,IEN,RIEN),$$RESDT(ROOT,IEN,RIEN))
 . I PROB<1 D ERR(ROOT,IEN,RIEN,MSG,.RETURN) Q
 . S @ROOT@(IEN,"load","Condition",RIEN,"problemIen")=PROB
 . I SCT'="" D SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,.RETURN)
 S RET=$$ADDPOV(.MSG,DFN,VISIT,ICD,$$NARR(ICD,ROOT,IEN,RIEN),FMDT,USER,SCT)
 I RET<1 D ERR(ROOT,IEN,RIEN,MSG,.RETURN) Q
 D LOADED(ROOT,IEN,RIEN,VISIT,ICD,ADDPL,$S(ADDPL:"Condition filed to RPMS Problem List and V POV through APCD APIs",1:"Condition filed to RPMS V POV through APCDALVR"),.RETURN)
 Q
 ;
VISIT(ROOT,IEN,RIEN) ; $$ - visit ien from Condition encounter reference
 N REF,VISIT
 S REF=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","encounter","reference"))
 I REF="" S REF=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","context","reference"))
 S VISIT=$$VISITREF^C0FWENC(ROOT,IEN,REF)
 I VISIT<1 S VISIT=$$TXVISIT(ROOT,IEN,REF)
 Q +VISIT
 ;
TXVISIT(ROOT,IEN,REF) ; $$ - visit ien from same-transaction Encounter fullUrl
 N ERIEN,ID,VISIT
 S REF=$G(REF)
 I REF="" Q 0
 S ERIEN=0
 F  S ERIEN=$O(@ROOT@(IEN,"json","entry",ERIEN)) Q:+ERIEN=0  D  Q:+$G(VISIT)>0
 . Q:$G(@ROOT@(IEN,"json","entry",ERIEN,"resource","resourceType"))'="Encounter"
 . S ID=$G(@ROOT@(IEN,"json","entry",ERIEN,"fullUrl"))
 . I ID="",REF["urn:uuid:" S ID="urn:uuid:"_$G(@ROOT@(IEN,"json","entry",ERIEN,"resource","id"))
 . I ID'=REF Q
 . S VISIT=+$G(@ROOT@(IEN,"load","Encounter",ERIEN,"visitIen"))
 Q +$G(VISIT)
 ;
CODE(ROOT,IEN,RIEN) ; $$ - first coding code
 Q $G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",1,"code"))
 ;
CODESYS(ROOT,IEN,RIEN) ; $$ - first coding system
 Q $G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",1,"system"))
 ;
RESICD(ROOT,IEN,RIEN,FMDT) ; $$ - ICD diagnosis ien from Condition.code codings (ICD first, then SNOMED)
 N CODE,CS,ICD,NI,SYS
 S ICD=0
 S NI=0 F  S NI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI)) Q:+NI=0  Q:ICD>0  D
 . S CODE=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"code"))
 . S SYS=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"system"))
 . Q:CODE=""
 . S CS=$$ICDCS(SYS,FMDT)
 . I CS>0 S ICD=$$ICDIEN(CODE,SYS,FMDT) Q:ICD>0
 . I $$SCTSYS(SYS) S ICD=$$SCTICD(CODE,FMDT) Q:ICD>0
 Q +ICD
 ;
SCTSYS(SYS) ; $$ - true if coding system is SNOMED CT
 S SYS=$$UP($G(SYS))
 Q $S(SYS["SNOMED":1,SYS["SCT":1,1:0)
 ;
SCT(ROOT,IEN,RIEN) ; $$ - first SNOMED CT code on Condition.code
 N CODE,NI,SYS
 S NI=0 F  S NI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI)) Q:+NI=0  D  Q:$G(CODE)'=""
 . S SYS=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"system"))
 . Q:'$$SCTSYS(SYS)
 . S CODE=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"code"))
 Q $G(CODE)
 ;
SCTDES(ROOT,IEN,RIEN) ; $$ - SNOMED designation code extension on SNOMED coding
 N EI,NI,SYS,URL,VAL
 S NI=0 F  S NI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI)) Q:+NI=0  D  Q:$G(VAL)'=""
 . S SYS=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"system"))
 . Q:'$$SCTSYS(SYS)
 . S EI=0 F  S EI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"extension",EI)) Q:+EI=0  D  Q:$G(VAL)'=""
 . . S URL=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"extension",EI,"url"))
 . . Q:URL'=$$SCTDESURL()
 . . S VAL=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"extension",EI,"valueString"))
 Q $G(VAL)
 ;
SCTDESURL() ; $$ - coding extension URL for SNOMED designation code
 Q "http://vistaplex.org/fhir/StructureDefinition/vista-snomed-designation-code"
 ;
SCTICD(SCT,FMDT) ; $$ - SNOMED CT code to diagnosis ien, preferring BSTS then Lexicon
 N ICD
 S ICD=$$BSTSICD(SCT,FMDT) I ICD>0 Q ICD
 Q $$SCTICD10(SCT)
 ;
BSTSICD(SCT,FMDT) ; $$ - SNOMED CT code to ICD diagnosis ien via local BSTS maps
 ; Prefer an active ICD-10 map, then an active ICD-9 map.
 ; WorldVistA KIDS stores both maps in node 3; ICD-10 rows are typed 10D.
 N CIEN,CODE,ICD,NODE,TYP
 I $G(SCT)="" Q 0
 I '$D(^BSTS(9002318.4,0)) Q 0
 S CIEN=+$O(^BSTS(9002318.4,"CODE",SCT,""))
 I CIEN<1 S CIEN=0 F  S CIEN=$O(^BSTS(9002318.4,CIEN)) Q:CIEN<1  Q:$P($G(^BSTS(9002318.4,CIEN,0)),U,2)=$G(SCT)
 I CIEN<1 Q 0
 S NODE=0 F  S NODE=$O(^BSTS(9002318.4,CIEN,2,NODE)) Q:NODE<1  D  Q:+$G(ICD)>0
 . S CODE=$P($G(^BSTS(9002318.4,CIEN,2,NODE,0)),U,8)
 . S ICD=$$ICDACT(CODE)
 I +$G(ICD)<1 S NODE=0 F  S NODE=$O(^BSTS(9002318.4,CIEN,3,NODE)) Q:NODE<1  D  Q:+$G(ICD)>0
 . S TYP=$P($G(^BSTS(9002318.4,CIEN,3,NODE,0)),U,3)
 . Q:TYP'="10D"
 . S CODE=$P($G(^BSTS(9002318.4,CIEN,3,NODE,0)),U,2)
 . S ICD=$$ICDACT(CODE)
 I +$G(ICD)<1 S NODE=0 F  S NODE=$O(^BSTS(9002318.4,CIEN,3,NODE)) Q:NODE<1  D  Q:+$G(ICD)>0
 . S TYP=$P($G(^BSTS(9002318.4,CIEN,3,NODE,0)),U,3)
 . Q:TYP="10D"
 . S CODE=$P($G(^BSTS(9002318.4,CIEN,3,NODE,0)),U,2)
 . S ICD=$$ICDACT9(CODE)
 Q +$G(ICD)
 ;
ICDACT9(ICDTX) ; $$ - ICD-9 diagnosis ien only when the code is active
 N RET
 S RET=0,ICDTX=$G(ICDTX) I ICDTX="" Q 0
 S RET=$$ICDDX^ICDEX(ICDTX,1)
 I +RET>0,$P(RET,U,10)'=1 S RET=0
 Q RET
 ;
SCTICD10(SCT) ; $$ - SNOMED CT code to ICD-10 diagnosis ien (SCTMAP, then Lexicon)
 ; Prefer explicit SCTMAP first so stale Lexicon R69. associations cannot win.
 ; Reject Lexicon catch-all R69 / R69. — that is Illness, unspecified, not a map.
 ; Reject inactive ICDDX rows (VEHU ships retired IENs that DATA2PCE refuses).
 N ICDTX,LEX,MAPVUID,RET,Y
 I $G(U)="" S U="^"
 S SCT=$G(SCT) I SCT="" Q 0
 S ICDTX=$$SCTMAP(SCT)
 S RET=$$ICDACT(ICDTX)
 I +RET>0 Q +RET
 S MAPVUID=5217693
 K LEX S Y=$$GETASSN^LEXTRAN1(SCT,MAPVUID)
 S ICDTX="" S ICDTX=$O(LEX(1,ICDTX))
 I $$ISR69(ICDTX) S ICDTX=""
 S RET=$$ICDACT(ICDTX)
 Q $S(+RET>0:+RET,1:0)
 ;
ICDACT(ICDTX) ; $$ - ICDDX ien only when code is active (#10=1)
 N RET
 S RET=0,ICDTX=$G(ICDTX) I ICDTX="" Q 0
 S RET=$$ICDDX^ICDEX(ICDTX,30)
 I +RET<1,ICDTX'?1.E1".",$L(ICDTX)=3 S RET=$$ICDDX^ICDEX(ICDTX_".",30)
 I +RET>0,$P(RET,U,10)'=1 S RET=0
 Q RET
 ;
ISR69(CODE) ; $$ - 1 if ICD string is the Illness-unspecified catch-all
 S CODE=$$UP($G(CODE))
 I CODE="R69"!(CODE="R69.") Q 1
 Q 0
 ;
SCTMAP(SCT) ; $$ - Explicit SCT→ICD-10 when Lexicon is stale or missing
 ; Use ACTIVE ICD-10-CM strings on current VEHU (trailing "." where required).
 ; HTN codes first: CMS165 value set; Lexicon 757.33 has returned R69. on fhir.
 I SCT=59621000 Q "I10." ; Essential hypertension
 I SCT=38341003 Q "I10." ; Hypertensive disorder
 I SCT=1201005 Q "I10." ; Benign essential hypertension
 I SCT=109570002 Q "K02.9" ; Primary dental caries
 I SCT=80967001 Q "K02.9" ; Dental caries
 I SCT=278598003 Q "K08.59" ; Leaking dental filling
 I SCT=278860009 Q "M54.50" ; Chronic low back pain
 I SCT=274531002 Q "R93.1" ; Abnormal cardiac diagnostic imaging
 I SCT=66383009 Q "K05.10" ; Gingivitis
 I SCT=18718003 Q "K05.6" ; Gingival disease
 I SCT=195662009 Q "J02.9" ; Acute viral pharyngitis
 I SCT=237602007 Q "E88.810" ; Metabolic syndrome
 I SCT=433144002 Q "N18.30" ; Chronic kidney disease stage 3
 I SCT=1255252008 Q "K08.20" ; Alveolar process resorption
 I SCT=278558000 Q "K08.59" ; Dental filling lost
 I SCT=278588009 Q "K08.59" ; Fractured dental filling
 I SCT=278602001 Q "K08.59" ; Loose dental filling
 I SCT=44054006 Q "E11.9" ; Type 2 diabetes mellitus
 I SCT=73211009 Q "E11.9" ; Diabetes mellitus
 I SCT=46635009 Q "E10.9" ; Type 1 diabetes mellitus
 I SCT=313436004 Q "E11.9" ; Type 2 diabetes mellitus without complication
 I SCT=230572002 Q "E11.40" ; Diabetic neuropathy
 ; Residual Synthea leftovers that Lexicon maps to R69 (P3 hygiene)
 I SCT=235019006 Q "K05.10" ; Periodontal disease / gingivitis family
 I SCT=735938006 Q "K05.10" ; Gingivitis
 I SCT=735937001 Q "K05.10" ; Acute gingivitis
 I SCT=735936005 Q "K05.10" ; Chronic gingivitis
 I SCT=735952002 Q "K05.6" ; Gingival disease
 I SCT=735938006 Q "K05.10"
 I SCT=735930004 Q "G47.9" ; Sleep disorder
 I SCT=442877003 Q "M54.50" ; Chronic pain? keep back-pain style
 I SCT=735607009 Q "M25.50" ; Chronic pain (finding) → unspecified joint pain proxy when R69
 I SCT=735950005 Q "Z73.4" ; Social isolation / inadequate social support proxy
 I SCT=224960004 Q "Z56.0" ; Unemployed
 I SCT=424553001 Q "O80." ; Uncomplicated pregnancy / normal pregnancy finding
 ; showfhir harvest 2026-09-28 — high-frequency Condition errors
 I SCT=444814009 Q "J01.90" ; Viral sinusitis
 I SCT=72892002 Q "O80." ; Normal pregnancy
 I SCT=1149222004 Q "T50.901A" ; Overdose
 I SCT=125605004 Q "T14.90XA" ; Fracture of bone (unspecified)
 I SCT=312608009 Q "S81.819A" ; Laceration - injury
 I SCT=384709000 Q "S93.409A" ; Sprain (morphologic)
 I SCT=44465007 Q "S93.401A" ; Sprain of ankle
 I SCT=307426000 Q "N30.00" ; Acute infective cystitis
 I SCT=266934004 Q "Z91.89" ; Transport problem (finding) — history/other
 I SCT=110030002 Q "S06.0X0A" ; Concussion injury of brain
 I SCT=6525002 Q "F19.20" ; Dependent drug abuse
 I SCT=39848009 Q "S13.4XXA" ; Whiplash injury to neck
 I SCT=48333001 Q "T30.0" ; Burn injury
 I SCT=65966004 Q "S52.90XA" ; Fracture of forearm
 I SCT=90460009 Q "S13.4XXA" ; Injury of neck
 I SCT=157141000119108 Q "R80.9" ; Proteinuria due to type 2 DM
 I SCT=307426000 Q "N30.00"
 I SCT=254837009 Q "C50.919" ; Malignant neoplasm of breast (check active later)
 I SCT=196416002 Q "J06.9" ; Acute upper respiratory infection
 I SCT=203646004 Q "M54.50" ; Low back pain family
 I SCT=403190006 Q "L82.1" ; Seborrheic keratosis family proxy
 I SCT=403191005 Q "L82.1"
 I SCT=312608009 Q "S81.819A"
 I SCT=283371005 Q "S91.019A" ; Laceration of foot family
 I SCT=284549007 Q "S61.419A" ; Laceration of hand
 I SCT=125605004 Q "T14.90XA"
 Q ""
 ;
ADDPL(ROOT,IEN,RIEN) ; $$ - 1=file to problem list (PL ADD), 0=visit POV only
 N EI,FND,VB,VS
 S (EI,FND)=0
 F  S EI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI)) Q:+EI=0  D
 . Q:$G(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI,"url"))'=$$PLURL()
 . S FND=1
 . S VB=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI,"valueBoolean"))
 . S VS=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI,"valueString"))
 . I VS'="" S VB=VS
 Q $S(FND:$$BOOLPL(VB),1:1)
 ;
NOSDX(ROOT,IEN,RIEN) ; $$ - Synthea situation/social finding, not a diagnosis
 N CAT,NI,TXT
 S TXT=$$UP($G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","text")))
 I TXT="" S TXT=$$UP($G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",1,"display")))
 I TXT["(SITUATION)" Q 1
 S CAT="",NI=0
 F  S NI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","category",NI)) Q:+NI=0  D
 . I $$UP($G(@ROOT@(IEN,"json","entry",RIEN,"resource","category",NI,"coding",1,"code")))["SOCIAL" S CAT=1
 I CAT Q 1
 I TXT'["(FINDING)" Q 0
 I TXT["EMPLOY" Q 1
 I TXT["UNEMPLOY" Q 1
 I TXT["LABOR FORCE" Q 1
 I TXT["EDUCATION" Q 1
 I TXT["EDUCATED" Q 1
 I TXT["HOUSING" Q 1
 I TXT["SOCIAL CONTACT" Q 1
 I TXT["SOCIAL ISOLATION" Q 1
 I TXT["VIOLENCE" Q 1
 I TXT["INTIMATE PARTNER" Q 1
 I TXT["STRESS (FINDING)" Q 1
 I TXT["MEDICATION REVIEW" Q 1
 I TXT["ALCOHOL DRINKING" Q 1
 I TXT["RECEIVED HIGHER" Q 1
 I TXT["MILITARY SERVICE" Q 1
 I TXT["RISK ACTIVITY" Q 1
 I TXT["CRIMINAL RECORD" Q 1
 I TXT["REFUGEE" Q 1
 I TXT["TRANSPORTATION" Q 1
 I TXT["(MORPHOLOGIC" Q 1
 Q 0
 ;
CAND(ROOT,IEN,RIEN) ; $$ - true if reminder generated a non-fileable candidate Condition
 N EI,URL,VAL
 S EI=0
 F  S EI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI)) Q:+EI=0  D  Q:$D(VAL)
 . S URL=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI,"url"))
 . Q:URL'="urn:reminders-on-fhir:writeback-status"
 . S VAL=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","extension",EI,"valueString"))
 Q $S($$UP($G(VAL))="CANDIDATE":1,1:0)
 ;
BOOLPL(V) ; $$ - truthy for PL ADD
 I $G(V)=0 Q 0
 I $G(V)=1 Q 1
 S V=$$UP($G(V))
 I V="" Q 0
 I V="0"!(V="FALSE")!(V="N")!(V="NO") Q 0
 Q 1
 ;
PLURL() ; $$ - Condition extension URL for Add to Problem List
 Q "http://vistaplex.org/fhir/StructureDefinition/vista-add-to-problem-list"
 ;
FMDT(ROOT,IEN,RIEN) ; $$ - onset as FileMan date/time
 ; Partial onsetDateTime (year, or year-month) is the historical onset.
 ; Expand to a full date before conversion. Do not substitute the visit.
 N DT
 S DT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","onsetDateTime"))
 I DT="" S DT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","recordedDate"))
 I DT?4N1"-"2N S DT=DT_"-01"
 I DT?4N S DT=DT_"-01-01"
 Q $$FHIRTFM^C0FWFUTL(DT)
 ;
RESDT(ROOT,IEN,RIEN) ; $$ - abatementDateTime as FileMan date/time ("" if not resolved)
 ; Partial dates expand like onset (FMDT). abatementString/Age/Range carry no date.
 N C0FWAD
 S C0FWAD=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","abatementDateTime"))
 I C0FWAD="" S C0FWAD=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","abatementPeriod","end"))
 I C0FWAD="" Q ""
 I C0FWAD?4N1"-"2N S C0FWAD=C0FWAD_"-01"
 I C0FWAD?4N S C0FWAD=C0FWAD_"-01-01"
 Q $$FHIRTFM^C0FWFUTL(C0FWAD)
 ;
ICDIEN(CODE,SYS,FMDT) ; $$ - ICD diagnosis ien for ICD-coded Condition
 N CS,RET
 S CODE=$G(CODE),SYS=$G(SYS)
 I CODE="" Q 0
 S CS=$$ICDCS(SYS,FMDT)
 I CS<1 Q 0
 S RET=$$ICDDX^ICDEX(CODE,CS)
 I +RET<1,CS=30,CODE'?1.E1".",$L(CODE)=3 S RET=$$ICDDX^ICDEX(CODE_".",CS)
 Q $S(+RET>0:+RET,1:0)
 ;
ICDCS(SYS,FMDT) ; $$ - ICDEX coding system id
 S SYS=$$UP($G(SYS))
 I SYS["SNOMED" Q 0
 I SYS["SCT" Q 0
 I SYS["ICD-10" Q 30
 I SYS["ICD10" Q 30
 I SYS["ICD-9" Q 1
 I SYS["ICD9" Q 1
 Q 0
 ;
NARR(ICD,ROOT,IEN,RIEN) ; $$ - problem narrative
 N TXT
 S TXT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","text"))
 I TXT="" S TXT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",1,"display"))
 I TXT'="" Q TXT
 Q $P($$ICDDX^ICDEX(ICD),"^",4)
 ;
SERCAT(VISIT,FMDT) ; $$ - service category
 N CAT
 S CAT=$P($G(^AUPNVSIT(+$G(VISIT),0)),"^",7)
 I CAT'="" Q CAT
 Q $S((+$G(FMDT)\1)<$$DT^XLFDT:"E",1:"A")
 ;
POVDT(PROBDATA,VISIT,ICD) ; Date an ambulatory POV so PCE accepts the ICD code
 ; PXAIPOVV checks ICD activity on the visit date for every category except
 ; E, and rejects a code that was inactive that day. ICD-10 starts 2015-10-01
 ; and some codes start later, so a Synthea history filed ambulatory fails
 ; ("not an active ICD code"). Category E is checked on the date the visit
 ; was created, which is why these filed before visits were filed ambulatory.
 ; PXAIVST keeps the category already stored on the visit, and the cover
 ; sheet needs ambulatory, so the category stays. EVENT D/T is the date PCE
 ; uses instead. Pass today only when the code is inactive on the visit date
 ; and active today; a code inactive today still fails.
 N C0FWCAT,C0FWVDT
 S C0FWCAT=$P($G(^AUPNVSIT(+$G(VISIT),0)),"^",7)
 I C0FWCAT="E" Q
 S C0FWVDT=+$P($G(^AUPNVSIT(+$G(VISIT),0)),"^")
 I C0FWVDT<1 Q
 I $$ICDON(ICD,C0FWVDT) Q
 I '$$ICDON(ICD,$$DT^XLFDT) Q
 S PROBDATA("DX/PL",1,"EVENT D/T")=$$DT^XLFDT
 Q
 ;
ICDON(ICD,C0FWDT) ; $$ - 1 when an ICD ien is active on a FileMan date
 ; Same check DATA2PCE uses (ISCACT^PXLEX). Absent PXLEX: do not rewrite the date.
 N C0FWCD,C0FWCS
 I $T(ISCACT^PXLEX)="" Q 1
 S C0FWCD=$$CODEC^ICDEX(80,+$G(ICD))
 I C0FWCD="" Q 0
 S C0FWCS=+$$CSI^ICDEX(80,+$G(ICD))
 I C0FWCS<1 Q 0
 Q $$ISCACT^PXLEX(C0FWCS,C0FWCD,+$G(C0FWDT))
 ;
PRIMARY(VISIT,ICD) ; $$ - primary diagnosis flag
 N DIAG,FOUND,IND
 S FOUND=0,IND=0
 F  S IND=$O(^AUPNVPOV("AD",+$G(VISIT),IND)) Q:+IND=0  D
 . I +$P($G(^AUPNVPOV(IND,0)),"^")=+$G(ICD),$P($G(^AUPNVPOV(IND,0)),"^",12)="P" S FOUND=2 Q
 . I $P($G(^AUPNVPOV(IND,0)),"^",12)="P" S FOUND=1
 Q $S(FOUND=0:1,FOUND=2:1,1:0)
 ;
HASPOV(VISIT,ICD) ; $$ - true if visit has a V POV row for diagnosis
 N IND
 S IND=0
 F  S IND=$O(^AUPNVPOV("AD",+$G(VISIT),IND)) Q:+IND=0  I +$P($G(^AUPNVPOV(IND,0)),"^")=+$G(ICD) Q
 Q $S(+IND>0:1,1:0)
 ;
PROBONLY(ROOT,IEN,RIEN,DFN,ICD,FMDT,USER,RETURN) ; File a Problem List row without an Encounter/V POV
 N MSG,PROB,SCT,SCTDES
 S PROB=$$PROB(DFN,ICD,FMDT)
 S SCT=$$SCT(ROOT,IEN,RIEN),SCTDES=$$SCTDES(ROOT,IEN,RIEN)
 I PROB>0 D  Q
 . I SCT'="" D SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,.RETURN)
 . D LOADED(ROOT,IEN,RIEN,0,ICD,0,"Problem-only Condition skipped; existing Problem List row reused",.RETURN)
 S PROB=$$ADDPROB(.MSG,DFN,ICD,$$NARR(ICD,ROOT,IEN,RIEN),FMDT,USER,SCT,SCTDES,$$ACTIVE(ROOT,IEN,RIEN),$$RESDT(ROOT,IEN,RIEN))
 I PROB<1 D ERR(ROOT,IEN,RIEN,MSG,.RETURN) Q
 S @ROOT@(IEN,"load","Condition",RIEN,"problemIen")=PROB
 I SCT'="" D SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,.RETURN)
 D LOADED(ROOT,IEN,RIEN,0,ICD,1,"Problem-only Condition filed to Problem List",.RETURN)
 Q
 ;
ADDPROB(ERR,DFN,ICD,NARR,FMDT,USER,SCT,SCTDES,C0FWST,C0FWRES) ; $$ - file Problem List row
 ; C0FWST = A|I (from $$ACTIVE), C0FWRES = FileMan resolved date (from $$RESDT)
 N APIERR,FAC,FDA,IEN,MSG,NARRIEN,NOW,C0FWPI
 S C0FWST=$S($G(C0FWST)="I":"I",1:"A"),C0FWRES=+$G(C0FWRES)
 S ERR="",NOW=$$NOW^XLFDT
 I +$G(DUZ)<1 S DUZ=USER
 I $G(DUZ(0))="" S DUZ(0)="@"
 I +$G(DUZ(2))<1 S DUZ(2)=$$DIV^C0FWCTX()
 S FAC=+$G(DUZ(2))
 I FAC<1!'$D(^AUTTLOC(FAC,0)) S FAC=+$O(^AUTTLOC(0))
 I $T(ADDPROB^APCDALV2)'="" D  Q $S(+$G(APIERR):0,1:$$PROB(DFN,ICD,FMDT))
 . S APIERR=$$ADDPROB^APCDALV2("`"_ICD,DFN,$$FMTE^XLFDT(NOW\1,"1D"),,$$NARRTXT(NARR),FAC,$$FMTE^XLFDT(NOW\1,"1D"),C0FWST,$$FMTE^XLFDT(FMDT\1,"1D"),"P",USER)
 . I APIERR S ERR="APCDALV2 failed to save Problem List row, error code "_APIERR
 . I 'APIERR,$$PROB(DFN,ICD,FMDT)<1 S ERR="APCDALV2 saved Problem List row but C0FW could not resolve the created problem",APIERR=4
 . ; APCDALV2 has no resolved-date parameter: file DATE RESOLVED (1.07) after, DD-guarded.
 . I 'APIERR,C0FWRES>0,$D(^DD(9000011,1.07,0)) S C0FWPI=$$PROB(DFN,ICD,FMDT) I C0FWPI>0 K FDA S FDA(9000011,C0FWPI_",",1.07)=C0FWRES\1 D FILE^DIE("","FDA","MSG")
 S NARRIEN=$$PNARR(NARR)
 I NARRIEN<1 S ERR="Unable to resolve provider narrative for Problem List" Q 0
 K FDA,IEN,MSG
 S FDA(9000011,"+1,",.01)=ICD
 S FDA(9000011,"+1,",.02)=DFN
 S FDA(9000011,"+1,",.03)=NOW\1
 S FDA(9000011,"+1,",.05)=NARRIEN
 I FAC>0 S FDA(9000011,"+1,",.06)=FAC
 ; .07 NMBR is required (unique per patient/location) — missing it yields
 ; "lacks some required identifiers" on WorldVistA EHR / SYN loads.
 S FDA(9000011,"+1,",.07)=$$NEXTNMBR(DFN,FAC)
 S FDA(9000011,"+1,",.08)=NOW\1
 S FDA(9000011,"+1,",.12)=C0FWST
 I C0FWRES>0,$D(^DD(9000011,1.07,0)) S FDA(9000011,"+1,",1.07)=C0FWRES\1
 I +$G(FMDT)>0 S FDA(9000011,"+1,",.13)=FMDT\1
 S FDA(9000011,"+1,",1.02)="T"
 S FDA(9000011,"+1,",1.03)=USER
 S FDA(9000011,"+1,",1.04)=USER
 S FDA(9000011,"+1,",1.05)=USER
 I $G(SCT)'="" S FDA(9000011,"+1,",80001)=SCT
 I $G(SCTDES)'="" S FDA(9000011,"+1,",80002)=SCTDES
 D UPDATE^DIE("","FDA","IEN","MSG")
 I $D(MSG) S ERR="Problem saving Problem List row: "_$G(MSG("DIERR",1,"TEXT",1)) Q 0
 Q +$G(IEN(1))
 ;
NEXTNMBR(DFN,FAC) ; $$ - next Problem List .07 NMBR for patient at location
 N LAST
 S FAC=+$G(FAC) I FAC<1 S FAC=+$O(^AUTTLOC(0))
 S LAST=+$O(^AUPNPROB("AA",+$G(DFN),FAC,""),-1)
 ; AA subscript is reverse NMBR in some builds — normalize to integer
 I LAST>999999 S LAST=+$RE(+$RE(LAST))
 Q LAST+1
 ;
ADDPOV(ERR,DFN,VISIT,ICD,NARR,FMDT,USER,SCT) ; $$ - file V POV only, without adding a Problem List row
 N CLIN,FDA,IENS,LOC,MSG,NARRIEN,NEWIEN
 S ERR=""
 I $$HASPOV(VISIT,ICD) Q 1
 S LOC=+$P($G(^AUPNVSIT(+$G(VISIT),0)),U,22)
 I $$RPMS^C0FWENC() D  Q $S($G(ERR)'="":0,1:1)
 . S NEWIEN=$$RPMSPOV^C0FWENC(.ERR,DFN,VISIT,ICD,$$NARRTXT(NARR),FMDT,LOC,USER,$$PRIMARY(VISIT,ICD),$G(SCT))
 S NARRIEN=$$PNARR(NARR)
 I NARRIEN<1 S ERR="Unable to resolve provider narrative for V POV" Q 0
 S CLIN=+$P($G(^SC(LOC,0)),U,7)
 K FDA,MSG
 S IENS="+1,"
 S FDA(9000010.07,IENS,.01)=ICD
 S FDA(9000010.07,IENS,.02)=DFN
 S FDA(9000010.07,IENS,.03)=VISIT
 S FDA(9000010.07,IENS,.04)=NARRIEN
 S FDA(9000010.07,IENS,.12)=$S($$PRIMARY(VISIT,ICD):"P",1:"S")
 S FDA(9000010.07,IENS,1201)=FMDT
 ; RPMS-only aux fields: set only when the local DD has them (VistA's
 ; V POV lacks 1203/1216; UPDATE^DIE hard-fails the whole record otherwise)
 I CLIN>0,$D(^DD(9000010.07,1203)) S FDA(9000010.07,IENS,1203)=CLIN
 S FDA(9000010.07,IENS,1204)=USER
 I $D(^DD(9000010.07,1216)) S FDA(9000010.07,IENS,1216)=$$NOW^XLFDT
 I $D(^DD(9000010.07,1217)) S FDA(9000010.07,IENS,1217)=USER
 D UPDATE^DIE("","FDA","","MSG")
 I $D(MSG) S ERR="Problem saving RPMS V POV: "_$G(MSG("DIERR",1,"TEXT",1)) Q 0
 Q 1
 ;
PNARR(TXT) ; $$ - provider narrative ien
 N FDA,IEN,MSG,RET
 S TXT=$E($G(TXT),1,160)
 I $L(TXT)<2 S TXT="FHIR CONDITION"
 S RET=+$O(^AUTNPOV("B",TXT,0))
 I RET>0 Q RET
 K FDA,IEN,MSG
 S FDA(9999999.27,"+1,",.01)=TXT
 D UPDATE^DIE("","FDA","IEN","MSG")
 Q +$G(IEN(1))
 ;
NARRTXT(TXT) ; $$ - provider narrative text accepted by RPMS APCD APIs
 S TXT=$E($G(TXT),1,160)
 I $L(TXT)<2 Q "FHIR CONDITION"
 Q TXT
 ;
PROB(DFN,ICD,FMDT) ; $$ - most recent active problem for patient/diagnosis
 N BEST,IFN,LM,ODT
 S (BEST,ODT)=0,IFN=0
 F  S IFN=$O(^AUPNPROB("AC",+$G(DFN),IFN)) Q:+IFN=0  D
 . Q:+$P($G(^AUPNPROB(IFN,0)),"^")'=+$G(ICD)
 . Q:$P($G(^AUPNPROB(IFN,1)),"^",2)="H"
 . S LM=+$P($G(^AUPNPROB(IFN,0)),"^",3)
 . I LM<1 S LM=+$P($G(^AUPNPROB(IFN,0)),"^",8)
 . I LM'<ODT S ODT=LM,BEST=IFN
 Q +BEST
 ;
SETSCT(PROB,SCT,SCTDES,ROOT,IEN,RIEN,RETURN) ; Store SNOMED fields on problem entry
 N DA,DIE,DR,ERR
 S PROB=+$G(PROB),SCT=$G(SCT),SCTDES=$G(SCTDES)
 I PROB<1!(SCT="") Q
 I '$D(DUZ) S DUZ=$$USER^C0FWENC()
 I $G(DUZ(0))="" S DUZ(0)="@"
 I +$G(DUZ(2))<1 S DUZ(2)=$$DIV^C0FWCTX()
 S DIE="^AUPNPROB(",DA=PROB,DR="80001////"_SCT
 I SCTDES'="" S DR=DR_";80002////"_SCTDES
 D ^DIE
 S @ROOT@(IEN,"load","Condition",RIEN,"problemIen")=PROB
 S @ROOT@(IEN,"load","Condition",RIEN,"snomedCode")=SCT
 I SCTDES'="" S @ROOT@(IEN,"load","Condition",RIEN,"snomedDesignationCode")=SCTDES
 S RETURN("domains","Condition","problemIen")=PROB
 S RETURN("domains","Condition","snomedCode")=SCT
 I SCTDES'="" S RETURN("domains","Condition","snomedDesignationCode")=SCTDES
 Q
 ;
ACTIVE(ROOT,IEN,RIEN) ; $$ - VistA problem active flag
 N ABATE,STAT
 S ABATE=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","abatementDateTime"))
 I ABATE'="" Q "I"
 S STAT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","clinicalStatus","coding",1,"code"))
 I STAT="" S STAT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","clinicalStatus"))
 S STAT=$$UP(STAT)
 Q $S(STAT["INACTIVE":"I",STAT["RESOLVED":"I",1:"A")
 ;
LOADED(ROOT,IEN,RIEN,VISIT,ICD,ADDPL,MSG,RETURN) ; Record loaded status
 D SET^C0FWSTAT(ROOT,IEN,RIEN,"Condition","Condition","loaded",$G(MSG),.RETURN)
 D CINFO(ROOT,IEN,RIEN,.RETURN)
 S @ROOT@(IEN,"load","Condition",RIEN,"visitIen")=+VISIT
 S @ROOT@(IEN,"load","Condition",RIEN,"diagnosisIen")=+ICD
 S @ROOT@(IEN,"load","Condition",RIEN,"addToProblemList")=+$G(ADDPL)
 S RETURN("domains","Condition","visitIen")=+VISIT
 S RETURN("domains","Condition","addToProblemList")=+$G(ADDPL)
 ; Direct LOAD^C0FWCON bypasses C0FWDOM, which otherwise clears the bundle cache.
 I $T(INV^C0FWCAC)'="" D INV^C0FWCAC(IEN,ROOT)
 Q
 ;
ERR(ROOT,IEN,RIEN,MSG,RETURN) ; Record error status
 D ERR^C0FWSTAT(ROOT,IEN,RIEN,"Condition","Condition",$G(MSG),.RETURN)
 D CINFO(ROOT,IEN,RIEN,.RETURN)
 Q
 ;
SKIP(ROOT,IEN,RIEN,MSG,RETURN) ; Record skipped status
 D SKIP^C0FWSTAT(ROOT,IEN,RIEN,"Condition","Condition",$G(MSG),.RETURN)
 D CINFO(ROOT,IEN,RIEN,.RETURN)
 Q
 ;
CINFO(ROOT,IEN,RIEN,RETURN) ; Add source Condition code/text to load log
 N CODE,DISP,NI,SYS,TXT
 Q:$G(ROOT)=""
 S IEN=+$G(IEN),RIEN=+$G(RIEN) Q:IEN<1!(RIEN<1)
 S (CODE,SYS,DISP)=""
 S TXT=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","text"))
 S NI=0 F  S NI=$O(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI)) Q:+NI=0  D  Q:CODE'=""
 . S CODE=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"code"))
 . S SYS=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"system"))
 . S DISP=$G(@ROOT@(IEN,"json","entry",RIEN,"resource","code","coding",NI,"display"))
 I CODE'="" S @ROOT@(IEN,"load","Condition",RIEN,"conditionCode")=CODE,RETURN("domains","Condition","conditionCode")=CODE
 I SYS'="" S @ROOT@(IEN,"load","Condition",RIEN,"conditionSystem")=SYS,RETURN("domains","Condition","conditionSystem")=SYS
 I DISP'="" S @ROOT@(IEN,"load","Condition",RIEN,"conditionDisplay")=DISP,RETURN("domains","Condition","conditionDisplay")=DISP
 I TXT="" S TXT=DISP
 I TXT'="" S @ROOT@(IEN,"load","Condition",RIEN,"conditionText")=TXT,RETURN("domains","Condition","conditionText")=TXT
 Q
 ;
ERRMSG(RET,ZZERR,ZZERDESC) ; $$ - DATA2PCE error text
 N MSG
 S MSG="DATA2PCE condition filing failed: "_$G(RET)
 S MSG=MSG_$$ARRTXT("ZZERDESC")_$$ARRTXT("ZZERR")
 Q MSG
 ;
WARNMSG(RET,ZZERR,ZZERDESC) ; $$ - DATA2PCE warning text
 N MSG
 S MSG="DATA2PCE returned non-clean status ("_$G(RET)_") after filing"
 S MSG=MSG_$$ARRTXT("ZZERDESC")_$$ARRTXT("ZZERR")
 Q MSG
 ;
ARRTXT(NAME) ; $$ - leaf text from a local array (DATA2PCE nests under $J)
 N BASE,MSG,NODE
 S MSG="",BASE=$NA(@NAME),NODE=BASE
 F  S NODE=$Q(@NODE) Q:NODE=""  Q:$E(NODE,1,$L(BASE))'=BASE  D
 . Q:$G(@NODE)=""
 . S MSG=MSG_" "_$E(NODE,$L(BASE)+1,999)_"="_$G(@NODE)
 Q MSG
 ;
LOG(ROOT,IEN,RIEN,TXT) ; Append operational log line
 S @ROOT@(IEN,"load","Condition",RIEN,"log",$O(@ROOT@(IEN,"load","Condition",RIEN,"log",""),-1)+1)=$G(TXT)
 Q
 ;
LOGARR(ROOT,IEN,RIEN,LABEL,ARY,INTRO) ; Append a local array snapshot to the load log
 N BASE,NODE,SEEN
 S LABEL=$G(LABEL,"ARRAY")
 S INTRO=$G(INTRO,"DATA2PCE input")
 D LOG(ROOT,IEN,RIEN,INTRO_" "_LABEL_":")
 S BASE=$NA(ARY),NODE=BASE,SEEN=0
 F  S NODE=$Q(@NODE) Q:NODE=""  Q:$E(NODE,1,$L(BASE))'=BASE  D
 . S SEEN=1
 . D LOG(ROOT,IEN,RIEN,LABEL_$E(NODE,$L(BASE)+1,999)_"="_$G(@NODE))
 I 'SEEN D LOG(ROOT,IEN,RIEN,LABEL_"=<empty>")
 Q
 ;
LOGPCE(ROOT,IEN,RIEN,ZZERR,ZZERDESC) ; Append DATA2PCE errors/warnings to the load log
 I $D(ZZERR) D LOGARR(ROOT,IEN,RIEN,"ZZERR",.ZZERR,"DATA2PCE output")
 I $D(ZZERDESC) D LOGARR(ROOT,IEN,RIEN,"ZZERDESC",.ZZERDESC,"DATA2PCE output")
 Q
 ;
UP(X) ; $$ - uppercase
 Q $TR($G(X),"abcdefghijklmnopqrstuvwxyz","ABCDEFGHIJKLMNOPQRSTUVWXYZ")
 ;
