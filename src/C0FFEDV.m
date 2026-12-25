C0FFEDV ; VEHU/Codex - Federated view: one patient, local plus remote ;Dec 25, 2026
 ;;0.1;C0FHIR PROJECT;;Dec 25, 2026
 ;
 ; After a patient is selected, pull the other sites into the federation
 ; cache and build one Bundle from this site's live record plus each
 ; remote site's own copy. The view is stored and indexed at
 ;   ^C0FCACHE("view",DFN,"cache",GEN)
 ; and never in fhir-intake, so /fhir cannot serve it.
 ; Plan: Vista-SMART-on-FHIR/docs/IRIS2_FEDERATED_SMART_PLAN.md
 ;
 Q
 ;
BUILD(C0FVDFN,C0FVOUT) ; Pull every remote site, then rebuild the view
 ; C0FVOUT("status")="local" (no federation entry), "ok", or "error"
 N C0FVID,C0FVTO
 N DFN,FILTER,FORM,RTN ; Kernel and the chart build may kill these names
 K C0FVOUT
 S C0FVTO=15 ; seconds per site
 S C0FVDFN=+$G(C0FVDFN),C0FVID=$$IDENT(C0FVDFN)
 I C0FVID="" S C0FVOUT("status")="local" Q
 L +^C0FCACHE("view",C0FVDFN):60 E  S C0FVOUT("status")="error",C0FVOUT("error")="view is being built" Q
 D PULL(C0FVID,.C0FVOUT)
 D MAKE(C0FVDFN,C0FVID,.C0FVOUT)
 L -^C0FCACHE("view",C0FVDFN)
 Q
 ;
WEB(C0FVRTN,C0FVFIL,C0FVDFN,C0FVTYPE,C0FVRID) ; $$ - answer one FHIR read from the view
 ; 1 answered, 0 use the local path, -1 the view could not be built or is unsafe
 N C0FVROOT,C0FVRES,C0FVBUN,C0FVERR,C0FVN,C0FVMAP,C0FVCNT,C0FVALL,C0FVF,C0FVOUT,C0FVE,C0FVBAD
 S C0FVDFN=+$G(C0FVDFN)
 I $$IDENT(C0FVDFN)="" Q 0
 S C0FVRES=$$RESTYPE^C0FWCAC($G(C0FVTYPE)) I C0FVRES="" Q 0
 S C0FVROOT=$$ROOT(C0FVDFN)
 I C0FVROOT="" D BUILD(C0FVDFN,.C0FVOUT) S C0FVROOT=$$ROOT(C0FVDFN)
 I C0FVROOT="" Q -1
 S C0FVMAP("Patient/"_C0FVDFN)="",C0FVBAD=0
 I $G(C0FVRID)'="",C0FVRID'="_search" D  Q $S(C0FVBAD:-1,1:$D(C0FVE)>0)
 . S C0FVN=+$O(@C0FVROOT@("SPO",C0FVRES_"/"_C0FVRID,"entry","")) Q:C0FVN<1
 . M C0FVE("resource")=@C0FVROOT@("bundle","entry",C0FVN,"resource")
 . I $$OTHER(.C0FVE,.C0FVMAP) S C0FVBAD=1 Q
 . K C0FVBUN M C0FVBUN=C0FVE("resource")
 . D SEND(.C0FVBUN,.C0FVRTN)
 ; FINDS stops at 200 by default and reports only what it returned. Ask for
 ; everything, so the total is true and a full search is the full record.
 M C0FVF=C0FVFIL
 S C0FVCNT=+$G(C0FVFIL("_count")),C0FVF("_count")=999999
 D FINDS^C0FWCAC(.C0FVF,C0FVROOT,C0FVRES,.C0FVBUN)
 S C0FVALL=+$G(C0FVBUN("total"))
 I C0FVCNT>0,C0FVCNT<C0FVALL D
 . S C0FVF("_count")=C0FVCNT K C0FVBUN
 . D FINDS^C0FWCAC(.C0FVF,C0FVROOT,C0FVRES,.C0FVBUN)
 . S C0FVBUN("total")=C0FVALL
 S C0FVN="" F  S C0FVN=$O(C0FVBUN("entry",C0FVN)) Q:C0FVN=""  D  Q:C0FVBAD
 . K C0FVE M C0FVE=C0FVBUN("entry",C0FVN)
 . I $$OTHER(.C0FVE,.C0FVMAP) S C0FVBAD=1
 I C0FVBAD Q -1
 D WARN(C0FVROOT,.C0FVBUN,C0FVCNT,C0FVALL)
 D SEND(.C0FVBUN,.C0FVRTN)
 Q 1
 ;
SEND(C0FVBUN,C0FVRTN) ; Encode one resource as the HTTP body
 N C0FVERR
 K C0FVRTN
 D TOJSON^C0FHIRBU(.C0FVBUN,.C0FVRTN,.C0FVERR)
 S HTTPRSP("mime")="application/fhir+json"
 Q
 ;
WARN(C0FVROOT,C0FVBUN,C0FVCNT,C0FVALL) ; Say so when the answer is not the whole, current record
 N C0FVS,C0FVST,C0FVI,C0FVN,C0FVOO
 S C0FVI=0,C0FVS=""
 F  S C0FVS=$O(@C0FVROOT@("meta","site",C0FVS)) Q:C0FVS=""  D
 . S C0FVST=$G(@C0FVROOT@("meta","site",C0FVS)) Q:C0FVST="ok"
 . S C0FVI=C0FVI+1,C0FVOO("issue",C0FVI,"severity")="warning",C0FVOO("issue",C0FVI,"code")="incomplete"
 . S C0FVOO("issue",C0FVI,"diagnostics")=$$SITENAME^C0FFEDC(C0FVS)_" could not be reached when this patient was selected. "_$S(C0FVST="stale":"Its last saved copy is included.",1:"Its records are not included.")
 I C0FVCNT>0,C0FVCNT<C0FVALL D
 . S C0FVI=C0FVI+1,C0FVOO("issue",C0FVI,"severity")="warning",C0FVOO("issue",C0FVI,"code")="incomplete"
 . S C0FVOO("issue",C0FVI,"diagnostics")="Showing "_C0FVCNT_" of "_C0FVALL_" matches because of _count. Leave _count out to get them all."
 Q:C0FVI<1
 S C0FVOO("resourceType")="OperationOutcome"
 S C0FVN=$O(C0FVBUN("entry",""),-1)+1
 M C0FVBUN("entry",C0FVN,"resource")=C0FVOO
 S C0FVBUN("entry",C0FVN,"search","mode")="outcome"
 Q
 ;
LOCAL() ; $$ - this site's code in the MPI rows
 Q $G(^C0FCACHE("local"),"iris2")
 ;
IDENT(C0FVDFN) ; $$ - federation identifier for a local DFN, or ""
 N C0FVI,C0FVN,C0FVHIT,C0FVROW
 S (C0FVI,C0FVHIT)=""
 I +$G(C0FVDFN)<1 Q ""
 F  S C0FVI=$O(^C0FCACHE("mpi",C0FVI)) Q:C0FVI=""  D  Q:C0FVHIT'=""
 . S C0FVN="" F  S C0FVN=$O(^C0FCACHE("mpi",C0FVI,C0FVN)) Q:C0FVN=""  D
 . . S C0FVROW=^C0FCACHE("mpi",C0FVI,C0FVN)
 . . I $P(C0FVROW,"^",1)=$$LOCAL(),$P(C0FVROW,"^",3)=C0FVDFN S C0FVHIT=C0FVI
 Q C0FVHIT
 ;
PULL(C0FVID,C0FVOUT) ; Refresh each remote site. A failed site keeps its last copy.
 N C0FVN,C0FVROW,C0FVS,C0FVB,C0FVD,C0FVOK,C0FVONE,C0FVSAME
 S C0FVN="" F  S C0FVN=$O(^C0FCACHE("mpi",C0FVID,C0FVN)) Q:C0FVN=""  D
 . S C0FVROW=^C0FCACHE("mpi",C0FVID,C0FVN)
 . S C0FVS=$P(C0FVROW,"^",1),C0FVB=$P(C0FVROW,"^",2),C0FVD=$P(C0FVROW,"^",3)
 . Q:C0FVS=$$LOCAL()
 . S C0FVSAME=$G(^C0FCACHE("pat",C0FVID,"site",C0FVS,"dfn"))=C0FVD
 . I $G(^C0FCACHE("pat",C0FVID,"site",C0FVS,"base"))'=C0FVB S C0FVSAME=0
 . ; A changed site row names another chart. Its old copy must not be reused.
 . I 'C0FVSAME D CLEAR^C0FFEDC(C0FVID,C0FVS) K ^C0FCACHE("bun",C0FVID,C0FVS)
 . K C0FVONE
 . I C0FVSAME S C0FVOK=$$REFRESH1^C0FFEDC(C0FVID,C0FVS,.C0FVONE)
 . E  S C0FVOK=$$LOAD1^C0FFEDC(C0FVID,C0FVS,C0FVB,C0FVD,.C0FVONE)
 . S C0FVOUT("site",C0FVS)=$S(C0FVOK:"ok",$D(^C0FCACHE("bun",C0FVID,C0FVS)):"stale",1:"missing")
 . I 'C0FVOK S C0FVOUT("site",C0FVS,"error")=$G(C0FVONE(C0FVID,C0FVS,"error"))
 Q
 ;
MAKE(C0FVDFN,C0FVID,C0FVOUT) ; Build the next generation, index it, then switch to it
 N C0FVREQ,C0FVBUN,C0FVN,C0FVS,C0FVGEN,C0FVROOT,C0FVOLD
 S C0FVREQ("DFN")=C0FVDFN,C0FVREQ("MODE")="DATERANGE",C0FVREQ("DOMAIN","ALL")=1
 D LIVE^C0FWCAC(.C0FVREQ,.C0FVBUN)
 I '$D(C0FVBUN("entry")) S C0FVOUT("status")="error",C0FVOUT("error")="local record is empty" Q
 S C0FVN=+$O(C0FVBUN("entry",""),-1),C0FVOUT("count",$$LOCAL())=C0FVN
 D SELF(.C0FVBUN,C0FVDFN,C0FVID)
 S C0FVS="" F  S C0FVS=$O(^C0FCACHE("bun",C0FVID,C0FVS)) Q:C0FVS=""  D
 . Q:C0FVS=$$LOCAL()
 . Q:'$$LISTED(C0FVID,C0FVS)
 . D ADDSITE(C0FVDFN,C0FVID,C0FVS,.C0FVBUN,.C0FVN,.C0FVOUT)
 S C0FVBUN("total")=C0FVN
 S C0FVROOT=$NA(^C0FCACHE("view")),C0FVOLD=+$G(^C0FCACHE("view",C0FVDFN,"cur")),C0FVGEN=C0FVOLD+1
 K @C0FVROOT@(C0FVDFN,"cache",C0FVGEN)
 M @C0FVROOT@(C0FVDFN,"cache",C0FVGEN,"bundle")=C0FVBUN
 S @C0FVROOT@(C0FVDFN,"cache",C0FVGEN,"meta","dfn")=C0FVDFN
 S @C0FVROOT@(C0FVDFN,"cache",C0FVGEN,"meta","createdAt")=$$NOW^C0FWCAC()
 M @C0FVROOT@(C0FVDFN,"cache",C0FVGEN,"meta","site")=C0FVOUT("site")
 D INDEX^C0FWCAC(C0FVROOT,C0FVDFN,C0FVGEN)
 S ^C0FCACHE("view",C0FVDFN,"cur")=C0FVGEN
 ; Keep one older generation for a request that is still reading it.
 S C0FVN="" F  S C0FVN=$O(^C0FCACHE("view",C0FVDFN,"cache",C0FVN)) Q:C0FVN=""  I C0FVN<C0FVOLD K ^C0FCACHE("view",C0FVDFN,"cache",C0FVN)
 S C0FVOUT("status")="ok",C0FVOUT("total")=C0FVBUN("total")
 Q
 ;
SELF(C0FVBUN,C0FVDFN,C0FVID) ; Local CarePlans and CareTeams name the patient by urn. Use the DFN.
 N C0FVI,C0FVK
 S C0FVI="" F  S C0FVI=$O(C0FVBUN("entry",C0FVI)) Q:C0FVI=""  D
 . F C0FVK="subject","patient","beneficiary","for" D
 . . I $G(C0FVBUN("entry",C0FVI,"resource",C0FVK,"reference"))=("urn:uuid:"_C0FVID) S C0FVBUN("entry",C0FVI,"resource",C0FVK,"reference")="Patient/"_C0FVDFN
 Q
 ;
LISTED(C0FVID,C0FVS) ; $$ - 1 when the MPI still lists this site for the person
 N C0FVN,C0FVHIT
 S C0FVHIT=0,C0FVN=""
 F  S C0FVN=$O(^C0FCACHE("mpi",C0FVID,C0FVN)) Q:C0FVN=""  I $P(^C0FCACHE("mpi",C0FVID,C0FVN),"^",1)=C0FVS S C0FVHIT=1
 Q C0FVHIT
 ;
ROOT(C0FVDFN) ; $$ - name of the current view, or ""
 N C0FVGEN
 S C0FVGEN=+$G(^C0FCACHE("view",+$G(C0FVDFN),"cur"))
 I C0FVGEN<1 Q ""
 Q $NA(^C0FCACHE("view",+C0FVDFN,"cache",C0FVGEN))
 ;
ADDSITE(C0FVDFN,C0FVID,C0FVS,C0FVBUN,C0FVN,C0FVOUT) ; Append one site's resources
 N C0FVSRC,C0FVI,C0FVTYPE,C0FVRID,C0FVNEW,C0FVMAP,C0FVTOK,C0FVJ,C0FVENT,C0FVCNT
 S C0FVSRC=$NA(^C0FCACHE("bun",C0FVID,C0FVS,"entry")),C0FVCNT=0
 S C0FVMAP("urn:uuid:"_C0FVID)="Patient/"_C0FVDFN
 ; First pass: every name a reference may use for a resource in this bundle.
 S C0FVI="" F  S C0FVI=$O(@C0FVSRC@(C0FVI)) Q:C0FVI=""  D
 . S C0FVTYPE=$G(@C0FVSRC@(C0FVI,"resource","resourceType")) Q:C0FVTYPE=""
 . S C0FVRID=$G(@C0FVSRC@(C0FVI,"resource","id")) S:C0FVRID="" C0FVRID="entry-"_C0FVI
 . S C0FVNEW=$S(C0FVTYPE="Patient":"Patient/"_C0FVDFN,1:C0FVTYPE_"/"_$$NEWID(C0FVS,C0FVRID))
 . S C0FVMAP(C0FVTYPE_"/"_C0FVRID)=C0FVNEW
 . I $G(@C0FVSRC@(C0FVI,"fullUrl"))'="" S C0FVMAP(@C0FVSRC@(C0FVI,"fullUrl"))=C0FVNEW
 . S C0FVJ="" F  S C0FVJ=$O(@C0FVSRC@(C0FVI,"resource","identifier",C0FVJ)) Q:C0FVJ=""  D
 . . S C0FVTOK=$G(@C0FVSRC@(C0FVI,"resource","identifier",C0FVJ,"system"))_"|"_$G(@C0FVSRC@(C0FVI,"resource","identifier",C0FVJ,"value"))
 . . S C0FVMAP(C0FVTYPE_"?identifier="_C0FVTOK)=C0FVNEW
 ; Second pass: copy, rename, and repoint. The local Patient is the only Patient.
 S C0FVI="" F  S C0FVI=$O(@C0FVSRC@(C0FVI)) Q:C0FVI=""  D
 . K C0FVENT M C0FVENT=@C0FVSRC@(C0FVI)
 . S C0FVTYPE=$G(C0FVENT("resource","resourceType")) Q:C0FVTYPE=""
 . Q:C0FVTYPE="Patient"
 . ; A resource about somebody else must not enter this person's record.
 . I $$OTHER(.C0FVENT,.C0FVMAP) S C0FVOUT("dropped",C0FVS)=$G(C0FVOUT("dropped",C0FVS))+1 Q
 . S C0FVRID=$G(C0FVENT("resource","id")) S:C0FVRID="" C0FVRID="entry-"_C0FVI
 . S C0FVNEW=$$NEWID(C0FVS,C0FVRID)
 . K C0FVENT("resource","id")
 . S C0FVENT("resource","id")=C0FVNEW,C0FVENT("fullUrl")=C0FVTYPE_"/"_C0FVNEW
 . D REFS(.C0FVENT,.C0FVMAP,C0FVS)
 . D ATTACH(.C0FVENT)
 . S C0FVN=C0FVN+1,C0FVCNT=C0FVCNT+1
 . M C0FVBUN("entry",C0FVN)=C0FVENT
 S C0FVOUT("count",C0FVS)=C0FVCNT
 Q
 ;
OTHER(C0FVENT,C0FVMAP) ; $$ - 1 when subject, patient, beneficiary or for is another Patient
 N C0FVK,C0FVREF,C0FVHIT
 S C0FVHIT=0
 F C0FVK="subject","patient","beneficiary","for" D
 . S C0FVREF=$G(C0FVENT("resource",C0FVK,"reference"))
 . I $E(C0FVREF,1,8)="Patient/",'$D(C0FVMAP(C0FVREF)) S C0FVHIT=1
 Q C0FVHIT
 ;
NEWID(C0FVS,C0FVRID) ; $$ - site-prefixed id. A FHIR id is at most 64 characters.
 N C0FVNEW
 S C0FVNEW=C0FVS_"-"_C0FVRID
 I $L(C0FVNEW)>64 S C0FVNEW=C0FVS_"-h"_$$HASH^C0FWCAC(C0FVRID)_"-"_$E(C0FVRID,$L(C0FVRID)-31,$L(C0FVRID))
 Q C0FVNEW
 ;
REFS(C0FVENT,C0FVMAP,C0FVS) ; Repoint every reference inside one entry
 N C0FVQ,C0FVLIST,C0FVI,C0FVREF,C0FVPAR,C0FVN
 S C0FVQ="C0FVENT",C0FVN=0
 F  S C0FVQ=$Q(@C0FVQ) Q:C0FVQ=""  I $QS(C0FVQ,$QL(C0FVQ))="reference" S C0FVN=C0FVN+1,C0FVLIST(C0FVN)=C0FVQ
 F C0FVI=1:1:C0FVN D
 . S C0FVQ=C0FVLIST(C0FVI),C0FVREF=@C0FVQ,C0FVPAR=$NA(@C0FVQ,$QL(C0FVQ)-1)
 . Q:C0FVREF=""  Q:$E(C0FVREF)="#"  Q:C0FVREF?1"http".1"s"1"://".E
 . I $D(C0FVMAP(C0FVREF)) S @C0FVQ=C0FVMAP(C0FVREF) Q
 . ; No target in the site's own bundle. Keep what it said; do not guess a link.
 . K @C0FVQ
 . I $E(C0FVREF,1,4)="urn:" D  Q
 . . Q:$D(@C0FVPAR@("identifier"))
 . . S @C0FVPAR@("identifier","system")="urn:ietf:rfc:3986",@C0FVPAR@("identifier","value")=C0FVREF
 . I $G(@C0FVPAR@("display"))="" S @C0FVPAR@("display")=C0FVREF_" at "_$$SITENAME^C0FFEDC(C0FVS)
 Q
 ;
ATTACH(C0FVENT) ; A remote Binary/id link would open this site's Binary of that id
 N C0FVI,C0FVA,C0FVURL,C0FVBASE
 S C0FVBASE=$G(C0FVENT("resource","meta","source"))
 S C0FVI="" F  S C0FVI=$O(C0FVENT("resource","content",C0FVI)) Q:C0FVI=""  D
 . S C0FVA=$NA(C0FVENT("resource","content",C0FVI,"attachment")),C0FVURL=$G(@C0FVA@("url"))
 . Q:C0FVURL=""  Q:C0FVURL["://"
 . K @C0FVA@("url") S @C0FVA@("url")=C0FVBASE_"/"_C0FVURL
 Q
 ;
