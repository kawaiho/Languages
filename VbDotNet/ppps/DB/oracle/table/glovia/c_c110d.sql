/***********************************************************************
 *                                                                     *
 *  Create Oracle Table and Alternate Key Index(es) for C_C110D.       *
 *                                                                     *
 *  Creation Date: 04/02/14  Time: 09:59:50  Oper: SYS  Term: TY000052 *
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
spool ../usersql/c_c110d.log
/*  Drop primary key for table C_C110D  */
alter table GLOVIA.C_C110D
    drop primary key cascade
;
create table GLOVIA.C_C110D
    ( CCN            varchar2(6)     default ' ' not null,
      ITEM           varchar2(30)    default ' ' not null,
      REVISION       varchar2(6)     default ' ' not null,
      VENDOR         varchar2(10)    default ' ' not null,
      PUR_LOC        varchar2(6)     default ' ' not null,
      EFFBEG_DATE    date                        not null,
      EFFEND_DATE    date,
      SET_VAL1       varchar2(20)    default ' ',
      SET_VAL2       varchar2(20)    default ' ',
      SET_VAL3       varchar2(20)    default ' ',
      SET_VAL4       varchar2(20)    default ' ',
      SET_VAL5       varchar2(20)    default ' ',
      SET_VAL6       varchar2(20)    default ' ',
      SET_VAL7       varchar2(20)    default ' ',
      SET_VAL8       varchar2(20)    default ' ',
      SET_VAL9       varchar2(20)    default ' ',
      SET_VAL10      varchar2(20)    default ' ',
      SET_VAL11      varchar2(20)    default ' ',
      SET_VAL12      varchar2(20)    default ' ',
      SET_VAL13      varchar2(20)    default ' ',
      SET_VAL14      varchar2(20)    default ' ',
      SET_VAL15      varchar2(20)    default ' ',
      SET_VAL16      varchar2(20)    default ' ',
      SET_VAL17      varchar2(20)    default ' ',
      SET_VAL18      varchar2(20)    default ' ',
      SET_VAL19      varchar2(20)    default ' ',
      SET_VAL20      varchar2(20)    default ' ',
      SET_VAL21      varchar2(20)    default ' ',
      SET_VAL22      varchar2(20)    default ' ',
      SET_VAL23      varchar2(20)    default ' ',
      SET_VAL24      varchar2(20)    default ' ',
      SET_VAL25      varchar2(20)    default ' ',
      SET_VAL26      varchar2(20)    default ' ',
      SET_VAL27      varchar2(20)    default ' ',
      SET_VAL28      varchar2(20)    default ' ',
      SET_VAL29      varchar2(20)    default ' ',
      SET_VAL30      varchar2(20)    default ' ',
      SET_VAL31      varchar2(20)    default ' ',
      SET_VAL32      varchar2(20)    default ' ',
      SET_VAL33      varchar2(20)    default ' ',
      SET_VAL34      varchar2(20)    default ' ',
      SET_VAL35      varchar2(20)    default ' ',
      SET_VAL36      varchar2(20)    default ' ',
      SET_VAL37      varchar2(20)    default ' ',
      SET_VAL38      varchar2(20)    default ' ',
      SET_VAL39      varchar2(20)    default ' ',
      SET_VAL40      varchar2(20)    default ' ',
      SET_VAL41      varchar2(20)    default ' ',
      SET_VAL42      varchar2(20)    default ' ',
      SET_VAL43      varchar2(20)    default ' ',
      SET_VAL44      varchar2(20)    default ' ',
      SET_VAL45      varchar2(20)    default ' ',
      SET_VAL46      varchar2(20)    default ' ',
      SET_VAL47      varchar2(20)    default ' ',
      SET_VAL48      varchar2(20)    default ' ',
      SET_VAL49      varchar2(20)    default ' ',
      SET_VAL50      varchar2(20)    default ' ',
      SET_VAL51      varchar2(20)    default ' ',
      SET_VAL52      varchar2(20)    default ' ',
      SET_VAL53      varchar2(20)    default ' ',
      SET_VAL54      varchar2(20)    default ' ',
      SET_VAL55      varchar2(20)    default ' ',
      SET_VAL56      varchar2(20)    default ' ',
      SET_VAL57      varchar2(20)    default ' ',
      SET_VAL58      varchar2(20)    default ' ',
      SET_VAL59      varchar2(20)    default ' ',
      SET_VAL60      varchar2(20)    default ' ',
      SET_VAL61      varchar2(20)    default ' ',
      SET_VAL62      varchar2(20)    default ' ',
      SET_VAL63      varchar2(20)    default ' ',
      SET_VAL64      varchar2(20)    default ' ',
      SET_VAL65      varchar2(20)    default ' ',
      SET_VAL66      varchar2(20)    default ' ',
      SET_VAL67      varchar2(20)    default ' ',
      SET_VAL68      varchar2(20)    default ' ',
      SET_VAL69      varchar2(20)    default ' ',
      SET_VAL70      varchar2(20)    default ' ',
      SET_VAL71      varchar2(20)    default ' ',
      SET_VAL72      varchar2(20)    default ' ',
      SET_VAL73      varchar2(20)    default ' ',
      SET_VAL74      varchar2(20)    default ' ',
      SET_VAL75      varchar2(20)    default ' ',
      SET_VAL76      varchar2(20)    default ' ',
      SET_VAL77      varchar2(20)    default ' ',
      SET_VAL78      varchar2(20)    default ' ',
      SET_VAL79      varchar2(20)    default ' ',
      SET_VAL80      varchar2(20)    default ' ',
      SET_VAL81      varchar2(20)    default ' ',
      SET_VAL82      varchar2(20)    default ' ',
      SET_VAL83      varchar2(20)    default ' ',
      SET_VAL84      varchar2(20)    default ' ',
      SET_VAL85      varchar2(20)    default ' ',
      SET_VAL86      varchar2(20)    default ' ',
      SET_VAL87      varchar2(20)    default ' ',
      SET_VAL88      varchar2(20)    default ' ',
      SET_VAL89      varchar2(20)    default ' ',
      SET_VAL90      varchar2(20)    default ' ',
      SET_VAL91      varchar2(20)    default ' ',
      SET_VAL92      varchar2(20)    default ' ',
      SET_VAL93      varchar2(20)    default ' ',
      SET_VAL94      varchar2(20)    default ' ',
      SET_VAL95      varchar2(20)    default ' ',
      SET_VAL96      varchar2(20)    default ' ',
      SET_VAL97      varchar2(20)    default ' ',
      SET_VAL98      varchar2(20)    default ' ',
      SET_VAL99      varchar2(20)    default ' ',
      SET_VAL100     varchar2(20)    default ' ',
      SET_VAL101     varchar2(20)    default ' ',
      SET_VAL102     varchar2(20)    default ' ',
      SET_VAL103     varchar2(20)    default ' ',
      SET_VAL104     varchar2(20)    default ' ',
      SET_VAL105     varchar2(20)    default ' ',
      SET_VAL106     varchar2(20)    default ' ',
      SET_VAL107     varchar2(20)    default ' ',
      SET_VAL108     varchar2(20)    default ' ',
      SET_VAL109     varchar2(20)    default ' ',
      SET_VAL110     varchar2(20)    default ' ',
      SET_VAL111     varchar2(20)    default ' ',
      SET_VAL112     varchar2(20)    default ' ',
      SET_VAL113     varchar2(20)    default ' ',
      SET_VAL114     varchar2(20)    default ' ',
      SET_VAL115     varchar2(20)    default ' ',
      SET_VAL116     varchar2(20)    default ' ',
      SET_VAL117     varchar2(20)    default ' ',
      SET_VAL118     varchar2(20)    default ' ',
      SET_VAL119     varchar2(20)    default ' ',
      SET_VAL120     varchar2(20)    default ' ',
      USER_ALPHA1    varchar2(10)    default ' ',
      USER_ALPHA2    varchar2(20)    default ' ',
      USER_ALPHA3    varchar2(30)    default ' ',
      USER_NUM1      number(11,4)    default 0,
      USER_NUM2      number(13,4)    default 0,
      USER_NUM3      number(15,4)    default 0,
      USER_DATE      date,
      USER_TIME      varchar2(6)     default ' ',
      LOCK_DATE      date,
      LOCK_TIME      varchar2(6)     default ' ',
      INSERT_DTM     varchar2(19)    default ' ',
      INSERT_PROGRAM varchar2(30)    default ' ',
      INSERT_ID      varchar2(20)    default ' ',
      UPDATE_DTM     varchar2(19)    default ' ',
      UPDATE_PROGRAM varchar2(30)    default ' ',
      UPDATE_ID      varchar2(20)    default ' ' )
      pctfree    5
      pctused    80
      initrans   1
      maxtrans   255
      tablespace DATA01
;
/*  Create primary key for table C_C110D  */
alter table GLOVIA.C_C110D
    add constraint PK_C_C110D primary key
           ( CCN,
             ITEM,
             REVISION,
             VENDOR,
             PUR_LOC,
             EFFBEG_DATE )
             using index
             initrans   2
             maxtrans   255
             tablespace INDEX01
             pctfree    10
;
/*  Create table and column comments for table C_C110D  */
comment on table C_C110D is
'    í≤íBîÔì‡ñÛê›íËíl'
;
comment on column C_C110D.CCN is
'[Help=     Company ]
[Heading=     CCN ]
[Short=     CCN ]
[Paging=     CCN ]'
;
comment on column C_C110D.ITEM is
'[Help=     Item Identification ]
[Heading=     Item ]
[Short=     Item ]
[Paging=     Item ]'
;
comment on column C_C110D.REVISION is
'[Help=     Item Revision Identification ]
[Heading=     Revision ]
[Short=     Rev ]
[Paging=     Rev ]'
;
comment on column C_C110D.VENDOR is
'[Help=     Supplier Identification ]
[Heading=     Vendor ]
[Short=     Vendor ]
[Paging=     Vendor ]'
;
comment on column C_C110D.PUR_LOC is
'[Help=     Purchasing Location for the Supplier ]
[Heading=     Location ]
[Short=     Location ]
[Paging=     Location ]'
;
comment on column C_C110D.EFFBEG_DATE is
'[Help=     Effective beginning Date ... ]
[Heading=     Beg Date ]
[Short=     Beg Date ]
[Paging=     Beg Date ]'
;
comment on column C_C110D.EFFEND_DATE is
'[Help=     Effective Ending Date ... ]
[Heading=     End Date ]
[Short=     End Date ]
[Paging=     End Date ]'
;
comment on column C_C110D.SET_VAL1 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL2 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL3 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL4 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL5 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL6 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL7 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL8 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL9 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL10 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL11 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL12 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL13 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL14 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL15 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL16 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL17 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL18 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL19 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL20 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL21 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL22 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL23 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL24 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL25 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL26 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL27 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL28 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL29 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL30 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL31 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL32 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL33 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL34 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL35 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL36 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL37 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL38 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL39 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL40 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL41 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL42 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL43 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL44 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL45 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL46 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL47 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL48 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL49 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL50 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL51 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL52 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL53 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL54 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL55 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL56 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL57 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL58 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL59 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL60 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL61 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL62 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL63 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL64 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL65 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL66 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL67 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL68 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL69 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL70 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL71 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL72 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL73 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL74 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL75 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL76 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL77 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL78 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL79 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL80 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL81 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL82 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL83 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL84 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL85 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL86 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL87 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL88 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL89 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL90 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL91 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL92 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL93 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL94 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL95 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL96 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL97 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL98 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL99 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL100 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL101 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL102 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL103 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL104 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL105 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL106 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL107 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL108 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL109 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL110 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL111 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL112 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL113 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL114 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL115 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL116 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL117 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL118 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL119 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.SET_VAL120 is
'[Help=     Setting Value ]
[Heading=     Setting Value ]
[Short=     SET VAL ]
[Paging=     SET VAL ]'
;
comment on column C_C110D.USER_ALPHA1 is
'[Help=     User Defined Alpha Field 1 ]
[Heading=     USER Alpha 1 ]
[Short=     Alpha 1 ]
[Paging=     Alpha 1 ]'
;
comment on column C_C110D.USER_ALPHA2 is
'[Help=     User Defined Alpha Field 2 ]
[Heading=     USER Alpha 2 ]
[Short=     Alpha 2 ]
[Paging=     Alpha 2 ]'
;
comment on column C_C110D.USER_ALPHA3 is
'[Help=     User Defined Alpha Field 3 ]
[Heading=     USER Alpha 3 ]
[Short=     Alpha 3 ]
[Paging=     Alpha 3 ]'
;
comment on column C_C110D.USER_NUM1 is
'[Help=     User Defined Numeric Field 1 ]
[Heading=     USER Num 1 ]
[Short=     Num 1 ]
[Paging=     Num 1 ]'
;
comment on column C_C110D.USER_NUM2 is
'[Help=     User Defined Numeric Field 2 ]
[Heading=     USER Num 2 ]
[Short=     Num 2 ]
[Paging=     Num 2 ]'
;
comment on column C_C110D.USER_NUM3 is
'[Help=     User Defined Numeric Field 3 ]
[Heading=     USER Num 3 ]
[Short=     Num 3 ]
[Paging=     Num 3 ]'
;
comment on column C_C110D.USER_DATE is
'[Help=     User Defined Date Field ]
[Heading=     USER Date ]
[Short=     USER Date ]
[Paging=     USER Date ]'
;
comment on column C_C110D.USER_TIME is
'[Help=     User Defined Time Field ]
[Heading=     USER Time ]
[Short=     Time ]
[Paging=     Time ]'
;
comment on column C_C110D.LOCK_DATE is
'[Help=     Date field for Lock Processing ]
[Heading=     Lock Date ]
[Short=     Lock Dte ]
[Paging=     Lock Dte ]'
;
comment on column C_C110D.LOCK_TIME is
'[Help=     Time field for Lock Processing ]
[Heading=     Lock Time ]
[Short=     Lock Time ]
[Paging=     Lock Time ]'
;
comment on column C_C110D.INSERT_DTM is
'[Help=     Insert Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Insert Dtm ]
[Short=     Ins Dtm ]
[Paging=     Ins Dtm ]'
;
comment on column C_C110D.INSERT_PROGRAM is
'[Help=     Insert Program ]
[Heading=     Insert Program ]
[Short=     Insert Program ]
[Paging=     Insert Program ]'
;
comment on column C_C110D.INSERT_ID is
'[Help=     Insert ID ]
[Heading=     Insert ID ]
[Short=     Insert ID ]
[Paging=     Insert ID ]'
;
comment on column C_C110D.UPDATE_DTM is
'[Help=     Last update Date and Time (Yyyy/MM/dd Hh24:Mi:Ss) ]
[Heading=     Update Dtm ]
[Short=     Updt Dtm ]
[Paging=     Updt Dtm ]'
;
comment on column C_C110D.UPDATE_PROGRAM is
'[Help=     Last update Program ]
[Heading=     Update Program ]
[Short=     Updt Program ]
[Paging=     Updt Program ]'
;
comment on column C_C110D.UPDATE_ID is
'[Help=     Update ID ]
[Heading=     Update ID ]
[Short=     Updt ID ]
[Paging=     Updt ID ]'
;
spool off
exit
