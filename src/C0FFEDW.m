C0FFEDW ; VEHU/Codex - Federated cache demo endpoint ;Dec 23, 2026
 ;;0.1;C0FHIR PROJECT;;Dec 23, 2026
 ;
 ; GET /fedcache?identifier=ID
 ; GET /fedcache?identifier=ID&view=html
 ; Pulls or refreshes ^C0FCACHE for one federation identifier and
 ; returns site counts plus Conditions with origin provenance.
 ; Also runs the cancer SPARQL value-set query against that cache.
 ;
 Q
 ;
WS(OUT,FILTER) ; %web GET handler
 N C0FIDENT,C0FOUT,C0FRES,C0FERR,C0FVIEW
 K OUT
 S C0FIDENT=$G(FILTER("identifier"))
 S C0FVIEW=$G(FILTER("view"))
 I C0FIDENT="" D  Q
 . S C0FRES("status")="error",C0FRES("error")="missing identifier"
 . D WRITE(.OUT,.C0FRES,C0FVIEW)
 D PULLID^C0FFEDC(C0FIDENT,.C0FOUT)
 D GATHER(C0FIDENT,.C0FOUT,.C0FRES)
 D WRITE(.OUT,.C0FRES,C0FVIEW)
 Q
 ;
GATHER(C0FIDENT,C0FOUT,C0FRES) ; Build the demo payload from the cache
 N C0FSITE,C0FID,C0FN,C0FCN,C0FCODE,C0FDISP
 K C0FRES
 S C0FRES("identifier")=C0FIDENT
 S C0FRES("ok")=+$G(C0FOUT("ok"))
 S C0FRES("fail")=+$G(C0FOUT("fail"))
 I $G(C0FOUT("error"))'="" S C0FRES("error")=C0FOUT("error")
 S C0FSITE="",C0FN=0
 F  S C0FSITE=$O(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE)) Q:C0FSITE=""  D
 . S C0FN=C0FN+1
 . S C0FRES("sites",C0FN,"site")=C0FSITE
 . S C0FRES("sites",C0FN,"name")=$$SITENAME^C0FFEDC(C0FSITE)
 . S C0FRES("sites",C0FN,"dfn")=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"dfn"))
 . S C0FRES("sites",C0FN,"status")=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"status"))
 . S C0FRES("sites",C0FN,"count")=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"count"))
 . S C0FRES("sites",C0FN,"error")=$G(^C0FCACHE("pat",C0FIDENT,"site",C0FSITE,"error"))
 . S C0FID=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,"Patient",""))
 . I C0FID'="" D
 . . S C0FRES("sites",C0FN,"patient")=C0FID
 . . S C0FRES("sites",C0FN,"patientName")=$G(^C0FCACHE("res",C0FSITE,"Patient",C0FID,"name",1,"text"))
 . . S C0FRES("sites",C0FN,"provenance")=$G(^C0FCACHE("prov",C0FSITE,"Patient",C0FID,"agent",1,"who","identifier","value"))
 S C0FCN=0,C0FSITE=""
 F  S C0FSITE=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE)) Q:C0FSITE=""  D
 . S C0FID=""
 . F  S C0FID=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,"Condition",C0FID)) Q:C0FID=""  D
 . . S C0FCN=C0FCN+1
 . . S C0FCODE=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","coding",1,"code"))
 . . S C0FDISP=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","coding",1,"display"))
 . . I C0FDISP="" S C0FDISP=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","text"))
 . . S C0FRES("conditions",C0FCN,"site")=C0FSITE
 . . S C0FRES("conditions",C0FCN,"id")=C0FID
 . . S C0FRES("conditions",C0FCN,"code")=C0FCODE
 . . S C0FRES("conditions",C0FCN,"display")=C0FDISP
 . . S C0FRES("conditions",C0FCN,"provenance")=$G(^C0FCACHE("prov",C0FSITE,"Condition",C0FID,"agent",1,"who","identifier","value"))
 S C0FRES("conditionCount")=C0FCN
 D BUNDLES(C0FIDENT,.C0FRES)
 D CANCER(C0FIDENT,.C0FRES)
 Q
 ;
BUNDLES(C0FIDENT,C0FRES) ; Rebuild one cached FHIR Bundle per origin site
 N C0FSITE,C0FTYPE,C0FID,C0FN
 S C0FSITE=""
 F  S C0FSITE=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE)) Q:C0FSITE=""  D
 . S C0FRES("bundles",C0FSITE,"resourceType")="Bundle"
 . S C0FRES("bundles",C0FSITE,"type")="collection"
 . S C0FN=0,C0FTYPE=""
 . F  S C0FTYPE=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,C0FTYPE)) Q:C0FTYPE=""  D
 . . S C0FID=""
 . . F  S C0FID=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,C0FTYPE,C0FID)) Q:C0FID=""  D
 . . . S C0FN=C0FN+1
 . . . M C0FRES("bundles",C0FSITE,"entry",C0FN,"resource")=^C0FCACHE("res",C0FSITE,C0FTYPE,C0FID)
 . . . S C0FRES("bundles",C0FSITE,"entry",C0FN,"fullUrl")=C0FTYPE_"/"_C0FID
 . S C0FRES("bundles",C0FSITE,"total")=C0FN
 Q
 ;
CANCER(C0FIDENT,C0FRES) ; Cancer SPARQL against cached Conditions; no remote SPARQL
 N AST,Q,C0FSET,C0FI,C0FSITE,C0FID,C0FC,C0FCODE,C0FDISP,C0FN,C0FHIT
 S C0FRES("cancerSource")="federation-cache"
 I $T(PARSE^C0XSPAR)=""!($T(EXPVALS^C0XSPAR)="") D  Q
 . S C0FRES("cancerError")="C0XSPAR is not available"
 S Q="PREFIX c0x: <urn:c0x:>"_$C(10)
 S Q=Q_"SELECT ?code ?resource WHERE {"_$C(10)
 S Q=Q_"  VALUES ?code FROM oid ""2.16.840.1.113883.3.526.3.1010"" ."_$C(10)
 S Q=Q_"  ?resource c0x:type ""Condition"" ."_$C(10)
 S Q=Q_"  ?resource c0x:code ?code ."_$C(10)
 S Q=Q_"}"_$C(10)_"LIMIT 80"
 S C0FRES("cancerSparql")=Q
 D PARSE^C0XSPAR(.AST,Q)
 I $G(AST("error"))'="" S C0FRES("cancerError")=AST("error") Q
 D EXPVALS^C0XSPAR(.AST)
 I $G(AST("error"))'="" S C0FRES("cancerError")=AST("error") Q
 S C0FI=0
 F  S C0FI=$O(AST("values","code",C0FI)) Q:'C0FI  S C0FSET(AST("values","code",C0FI))=""
 S (C0FN,C0FSITE)=0,C0FSITE=""
 F  S C0FSITE=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE)) Q:C0FSITE=""  D
 . S C0FID=""
 . F  S C0FID=$O(^C0FCACHE("idx",C0FIDENT,C0FSITE,"Condition",C0FID)) Q:C0FID=""  D
 . . S (C0FHIT,C0FC)=0,C0FCODE="",C0FDISP=""
 . . F  S C0FC=$O(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","coding",C0FC)) Q:'C0FC  D  Q:C0FHIT
 . . . S C0FCODE=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","coding",C0FC,"code"))
 . . . I C0FCODE="" Q
 . . . I '$D(C0FSET(C0FCODE)),$E(C0FCODE,$L(C0FCODE)-1,$L(C0FCODE))=".0",$D(C0FSET($E(C0FCODE,1,$L(C0FCODE)-2))) S C0FCODE=$E(C0FCODE,1,$L(C0FCODE)-2)
 . . . Q:'$D(C0FSET(C0FCODE))
 . . . S C0FHIT=1
 . . . S C0FDISP=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","coding",C0FC,"display"))
 . . Q:'C0FHIT
 . . I C0FN'<80 Q
 . . S C0FN=C0FN+1
 . . I C0FDISP="" S C0FDISP=$G(^C0FCACHE("res",C0FSITE,"Condition",C0FID,"code","text"))
 . . S C0FRES("cancer",C0FN,"site")=C0FSITE
 . . S C0FRES("cancer",C0FN,"id")=C0FID
 . . S C0FRES("cancer",C0FN,"code")=C0FCODE
 . . S C0FRES("cancer",C0FN,"display")=C0FDISP
 . . S C0FRES("cancer",C0FN,"resource")="Condition/"_C0FID
 . . S C0FRES("cancer",C0FN,"provenance")=$G(^C0FCACHE("prov",C0FSITE,"Condition",C0FID,"agent",1,"who","identifier","value"))
 S C0FRES("cancerCount")=C0FN
 Q
 ;
WRITE(OUT,C0FRES,C0FVIEW) ; JSON by default; HTML table when view=html
 N C0FERR
 I $G(C0FVIEW)="html" D  Q
 . D HTML(.OUT,.C0FRES)
 . S HTTPRSP("mime")="text/html"
 D TOJSON^C0FHIRBU(.C0FRES,.OUT,.C0FERR)
 S HTTPRSP("mime")="application/json"
 Q
 ;
HTML(OUT,C0FRES) ; Small demo page
 N C0FI,C0FLINE,C0FTEXT
 K OUT
 S C0FLINE=0
 D ADD(.OUT,.C0FLINE,"<!DOCTYPE html><html><head><meta charset=""utf-8""><title>Federation cache</title>")
 D ADD(.OUT,.C0FLINE,"<style>body{background:#fff;color:#111;font-family:sans-serif} table{border-collapse:collapse} td,th{border:1px solid #333;padding:4px 8px}</style>")
 D ADD(.OUT,.C0FLINE,"</head><body>")
 D ADD(.OUT,.C0FLINE,"<h1>Federation cache</h1>")
 D ADD(.OUT,.C0FLINE,"<form method=""get"" action=""/fedcache"">")
 D ADD(.OUT,.C0FLINE,"<label>Identifier <input name=""identifier"" value="""_$G(C0FRES("identifier"))_""" size=""40""></label>")
 D ADD(.OUT,.C0FLINE,"<input type=""hidden"" name=""view"" value=""html""> <button type=""submit"">Pull</button></form>")
 I $G(C0FRES("error"))'="" D ADD(.OUT,.C0FLINE,"<p>"_C0FRES("error")_"</p></body></html>") Q
 D ADD(.OUT,.C0FLINE,"<p>ok "_+$G(C0FRES("ok"))_" fail "_+$G(C0FRES("fail"))_" conditions "_+$G(C0FRES("conditionCount"))_"</p>")
 D ADD(.OUT,.C0FLINE,"<h2>Sites</h2><table border=""1""><tr><th>Site</th><th>DFN</th><th>Status</th><th>Count</th><th>Patient</th><th>Provenance</th></tr>")
 S C0FI=""
 F  S C0FI=$O(C0FRES("sites",C0FI)) Q:C0FI=""  D
 . S C0FTEXT="<tr><td>"_$G(C0FRES("sites",C0FI,"name"))_"</td><td>"_$G(C0FRES("sites",C0FI,"dfn"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("sites",C0FI,"status"))_"</td><td>"_$G(C0FRES("sites",C0FI,"count"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("sites",C0FI,"patientName"))_"</td><td>"_$G(C0FRES("sites",C0FI,"provenance"))_"</td></tr>"
 . D ADD(.OUT,.C0FLINE,C0FTEXT)
 D ADD(.OUT,.C0FLINE,"</table><h2>Conditions</h2><table border=""1""><tr><th>Site</th><th>Id</th><th>Code</th><th>Display</th><th>Provenance</th></tr>")
 S C0FI=""
 F  S C0FI=$O(C0FRES("conditions",C0FI)) Q:C0FI=""  D
 . S C0FTEXT="<tr><td>"_$G(C0FRES("conditions",C0FI,"site"))_"</td><td>"_$G(C0FRES("conditions",C0FI,"id"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("conditions",C0FI,"code"))_"</td><td>"_$G(C0FRES("conditions",C0FI,"display"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("conditions",C0FI,"provenance"))_"</td></tr>"
 . D ADD(.OUT,.C0FLINE,C0FTEXT)
 D ADD(.OUT,.C0FLINE,"</table><h2>Cancer SPARQL</h2>")
 I $G(C0FRES("cancerError"))'="" D ADD(.OUT,.C0FLINE,"<p>"_C0FRES("cancerError")_"</p></body></html>") Q
 D ADD(.OUT,.C0FLINE,"<p>source "_$G(C0FRES("cancerSource"))_" matches "_+$G(C0FRES("cancerCount"))_"</p>")
 D ADD(.OUT,.C0FLINE,"<table border=""1""><tr><th>Site</th><th>Id</th><th>Code</th><th>Display</th><th>Provenance</th></tr>")
 S C0FI=""
 F  S C0FI=$O(C0FRES("cancer",C0FI)) Q:C0FI=""  D
 . S C0FTEXT="<tr><td>"_$G(C0FRES("cancer",C0FI,"site"))_"</td><td>"_$G(C0FRES("cancer",C0FI,"id"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("cancer",C0FI,"code"))_"</td><td>"_$G(C0FRES("cancer",C0FI,"display"))
 . S C0FTEXT=C0FTEXT_"</td><td>"_$G(C0FRES("cancer",C0FI,"provenance"))_"</td></tr>"
 . D ADD(.OUT,.C0FLINE,C0FTEXT)
 D ADD(.OUT,.C0FLINE,"</table></body></html>")
 Q
 ;
ADD(OUT,C0FLINE,C0FTEXT) ; Append one HTML line
 S C0FLINE=C0FLINE+1
 S OUT(C0FLINE)=C0FTEXT
 Q
 ;
