/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_A308D.       *
 *                                                                     *
 *  Creation Date: 05/12/14  Time: 13:13:38  Oper: SYS  Term: TY000038 *
 *                                                                     *
 *  System Identifier: PROD  User ID: GLOVIA                           *
 *                                                                     *
 ***********************************************************************
 *                                                                     *
 *              Copyright (c) 2006 GLOVIA International LLC.           *
 *                        All rights reserved.                         *
 ***********************************************************************/
set term off
set feedback off
spool ../usersql/c_a308d.log
/*  Drop primary key for table C_A308D  */
alter table GLOVIA.C_A308D
    drop primary key cascade
;
create table GLOVIA.C_A308D
    ( LOGON_ID     varchar2(20)    default ' ',
      CCN          varchar2(6)     default ' ',
      ZONE_CD      varchar2(4)     default ' ',
      MAS_LOC      varchar2(3)     default ' ',
      LINE         varchar2(4)     default ' ',
      EFFBEG_DATE  date,
      BUDGET_GROUP varchar2(8)     default ' ',
      DELETE_FLG   varchar2(1)     default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_A308D  */
alter table GLOVIA.C_A308D
    add constraint PK_C_A308D primary key
using index
initrans   2
maxtrans   255
tablespace DATA01
pctfree    10
;
/*  Create table and column comments for table C_A308D  */
comment on table C_A308D is
'    É]Å[Éìó\éZíPà ïRïtÉèÅ[ÉN'
;
comment on column C_A308D.LOGON_ID is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.CCN is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.ZONE_CD is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.MAS_LOC is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.LINE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.EFFBEG_DATE is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.BUDGET_GROUP is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
comment on column C_A308D.DELETE_FLG is
'[Help=      ]
[Heading=      ]
[Short=      ]
[Paging=      ]'
;
spool off
exit
