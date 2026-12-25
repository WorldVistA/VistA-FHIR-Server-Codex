C0FFEDC ; VEHU/Codex - Federation cache load-zero pull ;Dec 23, 2026
 ;;0.1;C0FHIR PROJECT;;Dec 23, 2026
 ;
 ; Third lane. Separate from fhir-intake and from alt FHIR writeback.
 ; Load zero reads GET {base}?dfn= and stores each resource with
 ; origin-site provenance. There is no writeback entry into this cache.
 ;
 Q
 ;
QUEUE(C0FQIEN,C0FIDENT,C0FSITE,C0FBASE,C0FDFN) ; Queue one site pull for LOAD0
 ; MPI stand-in (host): scripts/read_registry.py --lookup ID --queue
 ; emits IDENT^SITE^BASE^DFN lines; QUEUEID feeds those into QUEUE.
 S C0FQIEN=+$G(C0FQIEN)
 I C0FQIEN<1 S C0FQIEN=$O(^C0FCACHE("queue",""),-1)+1
 S ^C0FCACHE("queue",C0FQIEN)=C0FIDENT_"^"_C0FSITE_"^"_C0FBASE_"^"_C0FDFN
 Q
 ;
QUEUEID(C0FIDENT,C0FLIST,C0FQN) ; Queue every F1 site for one identifier
 ; C0FLIST(n)=SITE^BASE^DFN, or the F1 line IDENT^SITE^BASE^DFN.
 ; Empty DFN rows are skipped. C0FQN returns how many rows were queued.
 N C0FI,C0FROW,C0FSITE,C0FBASE,C0FDFN,C0FQIEN
 S C0FIDENT=$G(C0FIDENT),C0FQN=0
 I C0FIDENT="" Q
 S C0FI=""
 F  S C0FI=$O(C0FLIST(C0FI)) Q:C0FI=""  D
 . S C0FROW=$G(C0FLIST(C0FI))
 . I $P(C0FROW,"^",1)=C0FIDENT S C0FROW=$P(C0FROW,"^",2,99)
 . S C0FSITE=$P(C0FROW,"^",1),C0FBASE=$P(C0FROW,"^",2),C0FDFN=$P(C0FROW,"^",3)
 . I C0FSITE=""!(C0FBASE="")!(+C0FDFN<1) Q
 . S C0FQIEN=0
 . D QUEUE(.C0FQIEN,C0FIDENT,C0FSITE,C0FBASE,C0FDFN)
 . S C0FQN=C0FQN+1
 Q
 ;
LOADID(C0FIDENT,C0FLIST,C0FOUT) ; Queue F1 sites, then pull each; one miss continues
 N C0FI,C0FROW,C0FSITE,C0FBASE,C0FDFN,C0FOK,C0FFAIL,C0FQN
 K C0FOUT
 S C0FIDENT=$G(C0FIDENT)
 I C0FIDENT="" D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="missing identifier"
 D QUEUEID(C0FIDENT,.C0FLIST,.C0FQN)
 I C0FQN<1 D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="no sites with a DFN"
 S (C0FOK,C0FFAIL)=0,C0FI=""
 F  S C0FI=$O(C0FLIST(C0FI)) Q:C0FI=""  D
 . S C0FROW=$G(C0FLIST(C0FI))
 . I $P(C0FROW,"^",1)=C0FIDENT S C0FROW=$P(C0FROW,"^",2,99)
 . S C0FSITE=$P(C0FROW,"^",1),C0FBASE=$P(C0FROW,"^",2),C0FDFN=$P(C0FROW,"^",3)
 . I C0FSITE=""!(C0FBASE="")!(+C0FDFN<1) Q
 . I $$LOAD1(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,.C0FOUT) S C0FOK=C0FOK+1
 . E  S C0FFAIL=C0FFAIL+1
 S ^C0FCACHE("meta","load")=$$NOW()
 S ^C0FCACHE("meta","ok")=C0FOK
 S ^C0FCACHE("meta","fail")=C0FFAIL
 S C0FOUT("ok")=C0FOK,C0FOUT("fail")=C0FFAIL,C0FOUT("queued")=C0FQN
 Q
 ;
MPISET(C0FIDENT,C0FN,C0FSITE,C0FBASE,C0FDFN) ; Store one F1 site row for an identifier
 S C0FIDENT=$G(C0FIDENT),C0FN=+$G(C0FN)
 I C0FIDENT=""!(C0FN<1) Q
 S ^C0FCACHE("mpi",C0FIDENT,C0FN)=$G(C0FSITE)_"^"_$G(C0FBASE)_"^"_$G(C0FDFN)
 Q
 ;
MPIGET(C0FIDENT,C0FLIST) ; Fill C0FLIST from the stored F1 site rows
 N C0FN
 K C0FLIST
 S C0FIDENT=$G(C0FIDENT),C0FN=""
 I C0FIDENT="" Q
 F  S C0FN=$O(^C0FCACHE("mpi",C0FIDENT,C0FN)) Q:C0FN=""  S C0FLIST(C0FN)=$G(^C0FCACHE("mpi",C0FIDENT,C0FN))
 Q
 ;
PULLID(C0FIDENT,C0FOUT) ; One identifier: first load from MPI, else refresh cached sites
 N C0FLIST
 K C0FOUT
 S C0FIDENT=$G(C0FIDENT)
 I C0FIDENT="" D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="missing identifier"
 D MPIGET(C0FIDENT,.C0FLIST)
 I '$D(C0FLIST) D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="no MPI sites for identifier"
 I $D(^C0FCACHE("pat",C0FIDENT,"site")) D REFRESHID(C0FIDENT,.C0FOUT) Q
 D LOADID(C0FIDENT,.C0FLIST,.C0FOUT)
 Q
 ;
REFRESHID(C0FIDENT,C0FOUT) ; Re-pull every site already cached for one identifier
 N C0FSITE,C0FOK,C0FFAIL,C0FONE
 K C0FOUT
 S C0FIDENT=$G(C0FIDENT)
 I C0FIDENT="" D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="missing identifier"
 I '$D(^C0FCACHE("pat",C0FIDENT,"site")) D  Q
 . S C0FOUT("ok")=0,C0FOUT("fail")=1,C0FOUT("error")="no cached sites to refresh"
 S (C0FOK,C0FFAIL)=0,C0FSITE=""
 F  S C0FSITE=$O(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE)) Q:C0FSITE=""  D
 . K C0FONE
 . I $$REFRESH1(C0FIDENT,C0FSITE,.C0FONE) S C0FOK=C0FOK+1
 . E  S C0FFAIL=C0FFAIL+1
 . S C0FOUT(C0FIDENT,C0FSITE,"status")=$G(C0FONE(C0FIDENT,C0FSITE,"status"))
 . S C0FOUT(C0FIDENT,C0FSITE,"count")=$G(C0FONE(C0FIDENT,C0FSITE,"count"))
 . S C0FOUT(C0FIDENT,C0FSITE,"error")=$G(C0FONE(C0FIDENT,C0FSITE,"error"))
 S ^C0FCACHE("meta","refresh")=$$NOW()
 S ^C0FCACHE("meta","ok")=C0FOK
 S ^C0FCACHE("meta","fail")=C0FFAIL
 S C0FOUT("ok")=C0FOK,C0FOUT("fail")=C0FFAIL
 Q
 ;
REFRESH1(C0FIDENT,C0FSITE,C0FOUT) ; Re-pull one cached site; replace that site's rows
 ; Uses the base and DFN already stored for this identifier and site.
 ; A failed GET leaves the previous cache rows in place.
 N C0FBASE,C0FDFN,C0FBUN,C0FERR,C0FURL,C0FCNT
 K C0FOUT
 S C0FIDENT=$G(C0FIDENT),C0FSITE=$G(C0FSITE)
 S C0FBASE=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"base"))
 S C0FDFN=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"dfn"))
 I C0FIDENT=""!(C0FSITE="")!(C0FBASE="")!(+C0FDFN<1) D  Q 0
 . S C0FERR="no cached base or dfn to refresh"
 . D FAIL(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FERR,.C0FOUT)
 S C0FURL=C0FBASE_$S(C0FBASE["?":"&",1:"?")_"dfn="_C0FDFN
 I '$$GET(C0FURL,.C0FBUN,.C0FERR) D FAIL(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FERR,.C0FOUT) Q 0
 D CLEAR(C0FIDENT,C0FSITE)
 S C0FCNT=$$STORE(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FURL,.C0FBUN)
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"url")=C0FURL
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"status")="ok"
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"count")=C0FCNT
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"refresh")=$$NOW()
 K ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"error")
 S C0FOUT(C0FIDENT,C0FSITE,"status")="ok"
 S C0FOUT(C0FIDENT,C0FSITE,"count")=C0FCNT
 Q 1
 ;
CLEAR(C0FIDENT,C0FSITE) ; Drop this identifier's cached rows for one site
 N C0FTYPE,C0FID
 S C0FTYPE=""
 F  S C0FTYPE=$O(^C0FCACHE("idx",$G(C0FIDENT),$G(C0FSITE),C0FTYPE)) Q:C0FTYPE=""  D
 . S C0FID=""
 . F  S C0FID=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,C0FTYPE,C0FID)) Q:C0FID=""  D
 . . K ^C0FCACHE("res",C0FSITE,C0FTYPE,C0FID)
 . . K ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID)
 K ^C0FCACHE("idx",$G(C0FIDENT),$G(C0FSITE))
 Q
 ;
LOAD0(C0FOUT) ; Bulk background load of every queued site pull
 N C0FQIEN,C0FROW,C0FOK,C0FFAIL
 K C0FOUT
 S (C0FOK,C0FFAIL,C0FQIEN)=0
 F  S C0FQIEN=$O(^C0FCACHE("queue",C0FQIEN)) Q:+C0FQIEN<1  D
 . S C0FROW=$G(^C0FCACHE("queue",C0FQIEN))
 . I $$LOAD1($P(C0FROW,"^",1),$P(C0FROW,"^",2),$P(C0FROW,"^",3),$P(C0FROW,"^",4),.C0FOUT) S C0FOK=C0FOK+1
 . E  S C0FFAIL=C0FFAIL+1
 S ^C0FCACHE("meta","load")=$$NOW()
 S ^C0FCACHE("meta","ok")=C0FOK
 S ^C0FCACHE("meta","fail")=C0FFAIL
 S C0FOUT("ok")=C0FOK,C0FOUT("fail")=C0FFAIL
 Q
 ;
LOAD1(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FOUT) ; Pull one patient from one site
 N C0FBUN,C0FERR,C0FURL,C0FCNT
 S C0FIDENT=$G(C0FIDENT),C0FSITE=$G(C0FSITE),C0FBASE=$G(C0FBASE),C0FDFN=$G(C0FDFN)
 I C0FIDENT=""!(C0FSITE="")!(C0FBASE="")!(+C0FDFN<1) D  Q 0
 . S C0FERR="missing identifier, site, base, or dfn"
 . D FAIL(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FERR,.C0FOUT)
 S C0FURL=C0FBASE_$S(C0FBASE["?":"&",1:"?")_"dfn="_C0FDFN
 I '$$GET(C0FURL,.C0FBUN,.C0FERR) D FAIL(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FERR,.C0FOUT) Q 0
 S C0FCNT=$$STORE(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FURL,.C0FBUN)
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"dfn")=C0FDFN
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"base")=C0FBASE
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"url")=C0FURL
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"status")="ok"
 S ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"count")=C0FCNT
 K ^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"error")
 S C0FOUT(C0FIDENT,C0FSITE,"status")="ok"
 S C0FOUT(C0FIDENT,C0FSITE,"count")=C0FCNT
 Q 1
 ;
GET(C0FURL,C0FBUN,C0FERR) ; GET one FHIR bundle
 N C0FRET,C0FHDR,C0FOPT,C0FSTAT,C0FJSON,C0FI,C0FN,C0FDEC,C0FTO
 ; C0FVTO is the shorter limit BUILD^C0FFEDV sets while someone waits to sign in.
 S C0FTO=$S(+$G(C0FVTO)>0:+C0FVTO,1:60)
 K C0FBUN,C0FERR,C0FRET,C0FHDR,C0FJSON,C0FDEC
 S C0FOPT("header",1)="Accept: application/fhir+json"
 S C0FSTAT=$$%^%WC(.C0FRET,"GET",C0FURL,"","application/fhir+json",C0FTO,.C0FHDR,.C0FOPT)
 I +$G(C0FSTAT)'=0 S C0FERR=C0FURL_": curl exit "_C0FSTAT Q 0
 I $G(C0FHDR("STATUS"))'="",(C0FHDR("STATUS")<200!(C0FHDR("STATUS")>299)) D  Q 0
 . S C0FERR=C0FURL_": HTTP "_C0FHDR("STATUS")
 S (C0FI,C0FN)=0
 F  S C0FI=$O(C0FRET(C0FI)) Q:C0FI=""  S C0FN=C0FN+1,C0FJSON(C0FN)=$G(C0FRET(C0FI))
 I C0FN<1,$D(C0FRET)#2 S C0FJSON(1)=C0FRET,C0FN=1
 I C0FN<1 S C0FERR=C0FURL_": empty response" Q 0
 D DECODE^XLFJSON("C0FJSON","C0FBUN","C0FDEC")
 I $D(C0FDEC) S C0FERR=C0FURL_": JSON decode failed" Q 0
 I $G(C0FBUN("resourceType"))'="Bundle" S C0FERR=C0FURL_": response is not a Bundle" Q 0
 I '$D(C0FBUN("entry")) S C0FERR=C0FURL_": Bundle has no entries" Q 0
 Q 1
 ;
STORE(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FURL,C0FBUN) ; Store resources and provenance
 N C0FI,C0FTYPE,C0FID,C0FCNT,C0FWHEN
 S C0FWHEN=$$NOW(),C0FCNT=0
 S C0FI=""
 F  S C0FI=$O(C0FBUN("entry",C0FI)) Q:C0FI=""  D
 . S C0FTYPE=$G(C0FBUN("entry",C0FI,"resource","resourceType"))
 . S C0FID=$G(C0FBUN("entry",C0FI,"resource","id"))
 . I C0FTYPE="" Q
 . I C0FID="" S C0FID="entry-"_C0FI
 . D STAMP(.C0FBUN,C0FI,C0FSITE,C0FBASE)
 . K ^C0FCACHE("res",C0FSITE,C0FTYPE,C0FID)
 . M ^C0FCACHE("res",C0FSITE,C0FTYPE,C0FID)=C0FBUN("entry",C0FI,"resource")
 . D PROV(C0FSITE,C0FTYPE,C0FID,C0FDFN,C0FURL,C0FWHEN)
 . S ^C0FCACHE("idx",C0FIDENT,C0FSITE,C0FTYPE,C0FID)=""
 . S C0FCNT=C0FCNT+1
 ; "res" is keyed by site and id, and one site may give two patients the same
 ; id (ServiceRequest/sr-mammo). Keep this person's own copy, with fullUrl.
 K ^C0FCACHE("bun",C0FIDENT,C0FSITE)
 M ^C0FCACHE("bun",C0FIDENT,C0FSITE,"entry")=C0FBUN("entry")
 Q C0FCNT
 ;
STAMP(C0FBUN,C0FI,C0FSITE,C0FBASE) ; Tag origin site on the cached resource
 N C0FTAG,C0FHAS
 S C0FBUN("entry",C0FI,"resource","meta","source")=C0FBASE
 ; A loaded slice may already carry this site's tag. Do not add it twice.
 S C0FTAG="",C0FHAS=0
 F  S C0FTAG=$O(C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG)) Q:C0FTAG=""  D
 . Q:$G(C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG,"system"))'="https://vistaplex.org/sid/federation-site"
 . I $G(C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG,"code"))=C0FSITE S C0FHAS=1
 Q:C0FHAS
 S C0FTAG=$O(C0FBUN("entry",C0FI,"resource","meta","tag"," "),-1)+1
 S C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG,"system")="https://vistaplex.org/sid/federation-site"
 S C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG,"code")=C0FSITE
 S C0FBUN("entry",C0FI,"resource","meta","tag",C0FTAG,"display")=$$SITENAME(C0FSITE)
 Q
 ;
PROV(C0FSITE,C0FTYPE,C0FID,C0FDFN,C0FURL,C0FWHEN) ; Write one Provenance resource
 N C0FPID
 S C0FPID=C0FSITE_"-"_C0FTYPE_"-"_C0FID
 K ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID)
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"resourceType")="Provenance"
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"id")=C0FPID
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"target",1,"reference")=C0FTYPE_"/"_C0FID
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"recorded")=C0FWHEN
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"agent",1,"who","display")=$$SITENAME(C0FSITE)
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"agent",1,"who","identifier","system")="https://vistaplex.org/sid/federation-site"
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"agent",1,"who","identifier","value")=C0FSITE
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"entity",1,"role")="source"
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"entity",1,"what","display")=C0FURL
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"entity",1,"what","identifier","system")="https://vistaplex.org/sid/federation-dfn"
 S ^C0FCACHE("prov",C0FSITE,C0FTYPE,C0FID,"entity",1,"what","identifier","value")=C0FDFN
 Q
 ;
GETRES(C0FSITE,C0FTYPE,C0FID,C0FOUT) ; Read one cached resource; no write path
 K C0FOUT
 I '$D(^C0FCACHE("res",$G(C0FSITE),$G(C0FTYPE),$G(C0FID))) Q 0
 M C0FOUT=^C0FCACHE("res",C0FSITE,C0FTYPE,C0FID)
 Q 1
 ;
FAIL(C0FIDENT,C0FSITE,C0FBASE,C0FDFN,C0FERR,C0FOUT) ; Record a failed site pull
 S ^C0FCACHE("pat",$G(C0FIDENT),"site",$G(C0FSITE),"dfn")=$G(C0FDFN)
 S ^C0FCACHE("pat",$G(C0FIDENT),"site",$G(C0FSITE),"base")=$G(C0FBASE)
 S ^C0FCACHE("pat",$G(C0FIDENT),"site",$G(C0FSITE),"status")="error"
 S ^C0FCACHE("pat",$G(C0FIDENT),"site",$G(C0FSITE),"error")=$G(C0FERR)
 S C0FOUT($G(C0FIDENT),$G(C0FSITE),"status")="error"
 S C0FOUT($G(C0FIDENT),$G(C0FSITE),"error")=$G(C0FERR)
 Q
 ;
SITENAME(C0FSITE) ; $$ - display name for a site code
 I C0FSITE="fhirdev" Q "DevFHIR"
 I C0FSITE="wvehr" Q "WorldVistA"
 I C0FSITE="rpmsfhir" Q "RPMS"
 I C0FSITE="iris2" Q "IRIS"
 Q C0FSITE
 ;
NOW() ; $$ - FHIR recorded time
 I $T(NOW^XLFDT)'="",$T(FM2FHIR^C0FHIRBU)'="" Q $$FM2FHIR^C0FHIRBU($$NOW^XLFDT)
 Q $H
 ;
 ;
