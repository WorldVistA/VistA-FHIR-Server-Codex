C0FWARR ; VEHU/Codex - bundles that arrived on the intake graph ;Nov 28, 2026
 ;;0.1;C0FHIR PROJECT;;Nov 28, 2026
 ;
 ; One line per stored bundle, keyed by the container clock ($H).
 ; ^fhir-intake("arrived",day,seconds,ien,seq)=kind^dfn^first^last^count
 ; LIST prints the previous calendar day. Pass a $H day to override.
 ;
 Q
 ;
NOTE(ROOT,KIND,IEN,DFN,FIRST,LAST) ; record one stored bundle
 N C0FDAY,C0FSEC,C0FSEQ,C0FCNT,C0FF,C0FL
 Q:$G(ROOT)=""
 Q:+$G(IEN)<1
 S C0FF=+$G(FIRST),C0FL=+$G(LAST),C0FCNT=C0FL-C0FF+1
 Q:C0FCNT<1
 S C0FDAY=+$H,C0FSEC=+$P($H,",",2)
 S C0FSEQ=$O(@ROOT@("arrived",C0FDAY,C0FSEC,IEN,""),-1)+1
 S @ROOT@("arrived",C0FDAY,C0FSEC,IEN,C0FSEQ)=$G(KIND)_"^"_+$G(DFN)_"^"_C0FF_"^"_C0FL_"^"_C0FCNT
 Q
 ;
LIST(DAY) ; print arrivals for one $H day (default yesterday)
 N C0FROOT,C0FDAY,C0FSEC,C0FIEN,C0FSEQ,C0FLINE,C0FN,C0FHH,C0FMM
 S C0FROOT=$$ROOT^C0FWGRT("fhir-intake")
 I C0FROOT="" W "no intake graph",! Q
 S C0FDAY=+$G(DAY) I C0FDAY<1 S C0FDAY=+$H-1
 I $L($T(HTFM^XLFDT)) W "day ",$$FMTE^XLFDT($$HTFM^XLFDT(C0FDAY)),!
 E  W "day ",C0FDAY,!
 S C0FN=0,C0FSEC=""
 F  S C0FSEC=$O(@C0FROOT@("arrived",C0FDAY,C0FSEC)) Q:C0FSEC=""  D
 . S C0FIEN=""
 . F  S C0FIEN=$O(@C0FROOT@("arrived",C0FDAY,C0FSEC,C0FIEN)) Q:C0FIEN=""  D
 . . S C0FSEQ=""
 . . F  S C0FSEQ=$O(@C0FROOT@("arrived",C0FDAY,C0FSEC,C0FIEN,C0FSEQ)) Q:C0FSEQ=""  D
 . . . S C0FLINE=$G(@C0FROOT@("arrived",C0FDAY,C0FSEC,C0FIEN,C0FSEQ))
 . . . S C0FN=C0FN+1,C0FHH=C0FSEC\3600,C0FMM=C0FSEC#3600\60
 . . . W $TR($J(C0FHH,2)," ","0"),":",$TR($J(C0FMM,2)," ","0")," "
 . . . W $P(C0FLINE,"^")," dfn=",$P(C0FLINE,"^",2)," ien=",C0FIEN
 . . . W " entries=",$P(C0FLINE,"^",3),"-",$P(C0FLINE,"^",4)
 . . . W " count=",$P(C0FLINE,"^",5),!
 W "arrivals ",C0FN,!
 Q
 ;
