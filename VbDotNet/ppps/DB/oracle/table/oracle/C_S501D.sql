------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS受入実績IF
-- 　　英名（実名）：C_S501D
--                                   2018/04/12(Thu) 18:03:13
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S501D_BACK AS SELECT * FROM C_S501D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S501D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S501D (
    JOB_NO                          VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- TOPICS送受信管理NO
    FILE_NAME                       VARCHAR2(60) DEFAULT ' '  NOT NULL ,    -- ファイル名
    RECORD_SEQ                      NUMBER(4) DEFAULT 0  NOT NULL ,         -- 明細番号
    CCN                             VARCHAR2(6) DEFAULT ' ' ,               -- 会社コード
    VENDOR                          VARCHAR2(5) DEFAULT ' ' ,               -- 仕入先コード
    VEN_LOC                         VARCHAR2(6) DEFAULT ' ' ,               -- 仕入先LOC
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' ' ,               -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' ' ,               -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' ' ,               -- 出荷場
    ITEM                            VARCHAR2(30) DEFAULT ' ' ,              -- 品番
    REVISION                        VARCHAR2(6) DEFAULT ' ' ,               -- 版数
    EFFBEG_DATE                     DATE ,                                  -- 適用開始日
    UKEJIS_COL01                    VARCHAR2(1) DEFAULT ' ' ,               -- データ識別
    UKEJIS_COL02                    VARCHAR2(1) DEFAULT ' ' ,               -- 発注区分
    UKEJIS_COL03                    NUMBER(5) DEFAULT 0 ,                   -- かんＳＥＬＦ　ＡＤＲ
    UKEJIS_COL04                    VARCHAR2(1) DEFAULT ' ' ,               -- 工場コード
    UKEJIS_COL05                    VARCHAR2(5) DEFAULT ' ' ,               -- 仕入先
    UKEJIS_COL06                    VARCHAR2(1) DEFAULT ' ' ,               -- 仕入先工区
    UKEJIS_COL07                    VARCHAR2(2) DEFAULT ' ' ,               -- 受入
    UKEJIS_COL08                    VARCHAR2(3) DEFAULT ' ' ,               -- 出荷場
    UKEJIS_COL09                    VARCHAR2(4) DEFAULT ' ' ,               -- 納入先
    UKEJIS_COL10                    VARCHAR2(1) DEFAULT ' ' ,               -- 納入先工区
    UKEJIS_COL11                    VARCHAR2(5) DEFAULT ' ' ,               -- 支給先
    UKEJIS_COL12                    VARCHAR2(1) DEFAULT ' ' ,               -- 支給先工区
    UKEJIS_COL13                    VARCHAR2(5) DEFAULT ' ' ,               -- 支給元
    UKEJIS_COL14                    VARCHAR2(1) DEFAULT ' ' ,               -- チケットカード＃
    UKEJIS_COL15                    VARCHAR2(4) DEFAULT ' ' ,               -- 背番号
    UKEJIS_COL16                    VARCHAR2(20) DEFAULT ' ' ,              -- 品番
    UKEJIS_COL17                    NUMBER(5) DEFAULT 0 ,                   -- 収容数
    UKEJIS_COL18                    VARCHAR2(5) DEFAULT ' ' ,               -- 発注納番
    UKEJIS_COL19                    NUMBER(2) DEFAULT 0 ,                   -- 頁Ｎｏ
    UKEJIS_COL20                    NUMBER(2) DEFAULT 0 ,                   -- 行Ｎｏ
    UKEJIS_COL21                    DATE ,                                  -- 納入日
    UKEJIS_COL22                    VARCHAR2(10) DEFAULT ' ' ,              -- 納入便
    UKEJIS_COL23                    DATE ,                                  -- 発注日
    UKEJIS_COL24                    VARCHAR2(30) DEFAULT ' ' ,              -- 発注便
    UKEJIS_COL25                    DATE ,                                  -- 受入日
    UKEJIS_COL26                    DATE ,                                  -- 中継地納入日
    UKEJIS_COL27                    NUMBER(2) DEFAULT 0 ,                   -- 中継地納入便
    UKEJIS_COL28                    NUMBER(3) DEFAULT 0 ,                   -- 箱数
    UKEJIS_COL29                    NUMBER(6) DEFAULT 0 ,                   -- 納入数
    UKEJIS_COL30                    NUMBER(1) DEFAULT 0 ,                   -- 分納回数
    UKEJIS_COL31                    VARCHAR2(5) DEFAULT ' ' ,               -- 箱種
    UKEJIS_COL32                    NUMBER(5) DEFAULT 0 ,                   -- 箱容積
    UKEJIS_COL33                    NUMBER(30) DEFAULT 0 ,                  -- 打切フラグ
    UKEJIS_COL34                    NUMBER(20) DEFAULT 0 ,                  -- 打切残数
    UKEJIS_COL35                    NUMBER(5) DEFAULT 0 ,                   -- 受付Ｎｏ
    UKEJIS_COL36                    VARCHAR2(1) DEFAULT ' ' ,               -- 受給区分
    UKEJIS_COL37                    VARCHAR2(5) DEFAULT ' ' ,               -- TMC支給先
    UKEJIS_COL38                    VARCHAR2(1) DEFAULT ' ' ,               -- TMC支給先工区
    UKEJIS_COL39                    VARCHAR2(5) DEFAULT ' ' ,               -- TMC支給元1
    UKEJIS_COL40                    VARCHAR2(1) DEFAULT ' ' ,               -- TMC支給元1工区
    UKEJIS_COL41                    VARCHAR2(5) DEFAULT ' ' ,               -- TMC支給元2
    UKEJIS_COL42                    VARCHAR2(1) DEFAULT ' ' ,               -- TMC支給元2工区
    UKEJIS_COL43                    VARCHAR2(5) DEFAULT ' ' ,               -- TMC仕入先
    UKEJIS_COL44                    VARCHAR2(1) DEFAULT ' ' ,               -- TMC仕入先工区
    UKEJIS_COL45                    VARCHAR2(2) DEFAULT ' ' ,               -- TMC受入
    UKEJIS_COL46                    VARCHAR2(3) DEFAULT ' ' ,               -- TMC出荷場
    UKEJIS_COL47                    VARCHAR2(4) DEFAULT ' ' ,               -- TMC背番号
    UKEJIS_COL48                    VARCHAR2(12) DEFAULT ' ' ,              -- TMC品番
    PUR_CCN                         VARCHAR2(6) DEFAULT ' ' ,               -- 購買CCN
    PO_NUM                          VARCHAR2(20) DEFAULT ' ' ,              -- 購買オーダ
    PO_LINE                         VARCHAR2(4) DEFAULT ' ' ,               -- 購買ライン
    PO_DEL_NUM                      VARCHAR2(3) DEFAULT ' ' ,               -- 納入ライン
    DELV_NUM                        VARCHAR2(3) DEFAULT ' ' ,               -- 納入便
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' ' ,               -- 予算単位
    BUDGET_GROUP_SHORT              VARCHAR2(4) DEFAULT ' ' ,               -- 予算単位略名
    FREE_SPACE                      VARCHAR2(14) DEFAULT ' ' ,              -- あき
    USER_ALPHA1                     VARCHAR2(10) DEFAULT ' ' ,              -- ユーザ英字１
    USER_ALPHA2                     VARCHAR2(20) DEFAULT ' ' ,              -- ユーザ英字２
    USER_ALPHA3                     VARCHAR2(30) DEFAULT ' ' ,              -- ユーザ英字３
    USER_NUM1                       NUMBER(11,4) DEFAULT 0 ,                -- ユーザ数字１
    USER_NUM2                       NUMBER(13,4) DEFAULT 0 ,                -- ユーザ数字２
    USER_NUM3                       NUMBER(15,4) DEFAULT 0 ,                -- ユーザ数字３
    USER_DATE                       DATE ,                                  -- ユーザ日付
    USER_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- ユーザ時間
    LOCK_DATE                       DATE ,                                  -- タイムスタンプ日付
    LOCK_TIME                       VARCHAR2(6) DEFAULT ' ' ,               -- タイムスタンプ時刻
    INSERT_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ登録日時
    INSERT_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ登録元プログラム
    INSERT_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ登録元リソース
    UPDATE_DTM                      VARCHAR2(19) DEFAULT ' ' ,              -- データ更新日時
    UPDATE_PROGRAM                  VARCHAR2(30) DEFAULT ' ' ,              -- データ更新元プログラム
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' )              -- データ更新元リソース
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA1
    STORAGE ( INITIAL 107959K NEXT 10796K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S501D IS 'TOPICS受入実績IF';

COMMENT ON COLUMN C_S501D.JOB_NO IS 'TOPICS送受信管理NO';
COMMENT ON COLUMN C_S501D.FILE_NAME IS 'ファイル名';
COMMENT ON COLUMN C_S501D.RECORD_SEQ IS '明細番号';
COMMENT ON COLUMN C_S501D.CCN IS '会社コード';
COMMENT ON COLUMN C_S501D.VENDOR IS '仕入先コード';
COMMENT ON COLUMN C_S501D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S501D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S501D.RECV IS '受入';
COMMENT ON COLUMN C_S501D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S501D.ITEM IS '品番';
COMMENT ON COLUMN C_S501D.REVISION IS '版数';
COMMENT ON COLUMN C_S501D.EFFBEG_DATE IS '適用開始日';
COMMENT ON COLUMN C_S501D.UKEJIS_COL01 IS 'データ識別';
COMMENT ON COLUMN C_S501D.UKEJIS_COL02 IS '発注区分';
COMMENT ON COLUMN C_S501D.UKEJIS_COL03 IS 'かんＳＥＬＦ　ＡＤＲ';
COMMENT ON COLUMN C_S501D.UKEJIS_COL04 IS '工場コード';
COMMENT ON COLUMN C_S501D.UKEJIS_COL05 IS '仕入先';
COMMENT ON COLUMN C_S501D.UKEJIS_COL06 IS '仕入先工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL07 IS '受入';
COMMENT ON COLUMN C_S501D.UKEJIS_COL08 IS '出荷場';
COMMENT ON COLUMN C_S501D.UKEJIS_COL09 IS '納入先';
COMMENT ON COLUMN C_S501D.UKEJIS_COL10 IS '納入先工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL11 IS '支給先';
COMMENT ON COLUMN C_S501D.UKEJIS_COL12 IS '支給先工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL13 IS '支給元';
COMMENT ON COLUMN C_S501D.UKEJIS_COL14 IS 'チケットカード＃';
COMMENT ON COLUMN C_S501D.UKEJIS_COL15 IS '背番号';
COMMENT ON COLUMN C_S501D.UKEJIS_COL16 IS '品番';
COMMENT ON COLUMN C_S501D.UKEJIS_COL17 IS '収容数';
COMMENT ON COLUMN C_S501D.UKEJIS_COL18 IS '発注納番';
COMMENT ON COLUMN C_S501D.UKEJIS_COL19 IS '頁Ｎｏ';
COMMENT ON COLUMN C_S501D.UKEJIS_COL20 IS '行Ｎｏ';
COMMENT ON COLUMN C_S501D.UKEJIS_COL21 IS '納入日';
COMMENT ON COLUMN C_S501D.UKEJIS_COL22 IS '納入便';
COMMENT ON COLUMN C_S501D.UKEJIS_COL23 IS '発注日';
COMMENT ON COLUMN C_S501D.UKEJIS_COL24 IS '発注便';
COMMENT ON COLUMN C_S501D.UKEJIS_COL25 IS '受入日';
COMMENT ON COLUMN C_S501D.UKEJIS_COL26 IS '中継地納入日';
COMMENT ON COLUMN C_S501D.UKEJIS_COL27 IS '中継地納入便';
COMMENT ON COLUMN C_S501D.UKEJIS_COL28 IS '箱数';
COMMENT ON COLUMN C_S501D.UKEJIS_COL29 IS '納入数';
COMMENT ON COLUMN C_S501D.UKEJIS_COL30 IS '分納回数';
COMMENT ON COLUMN C_S501D.UKEJIS_COL31 IS '箱種';
COMMENT ON COLUMN C_S501D.UKEJIS_COL32 IS '箱容積';
COMMENT ON COLUMN C_S501D.UKEJIS_COL33 IS '打切フラグ';
COMMENT ON COLUMN C_S501D.UKEJIS_COL34 IS '打切残数';
COMMENT ON COLUMN C_S501D.UKEJIS_COL35 IS '受付Ｎｏ';
COMMENT ON COLUMN C_S501D.UKEJIS_COL36 IS '受給区分';
COMMENT ON COLUMN C_S501D.UKEJIS_COL37 IS 'TMC支給先';
COMMENT ON COLUMN C_S501D.UKEJIS_COL38 IS 'TMC支給先工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL39 IS 'TMC支給元1';
COMMENT ON COLUMN C_S501D.UKEJIS_COL40 IS 'TMC支給元1工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL41 IS 'TMC支給元2';
COMMENT ON COLUMN C_S501D.UKEJIS_COL42 IS 'TMC支給元2工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL43 IS 'TMC仕入先';
COMMENT ON COLUMN C_S501D.UKEJIS_COL44 IS 'TMC仕入先工区';
COMMENT ON COLUMN C_S501D.UKEJIS_COL45 IS 'TMC受入';
COMMENT ON COLUMN C_S501D.UKEJIS_COL46 IS 'TMC出荷場';
COMMENT ON COLUMN C_S501D.UKEJIS_COL47 IS 'TMC背番号';
COMMENT ON COLUMN C_S501D.UKEJIS_COL48 IS 'TMC品番';
COMMENT ON COLUMN C_S501D.PUR_CCN IS '購買CCN';
COMMENT ON COLUMN C_S501D.PO_NUM IS '購買オーダ';
COMMENT ON COLUMN C_S501D.PO_LINE IS '購買ライン';
COMMENT ON COLUMN C_S501D.PO_DEL_NUM IS '納入ライン';
COMMENT ON COLUMN C_S501D.DELV_NUM IS '納入便';
COMMENT ON COLUMN C_S501D.BUDGET_GROUP IS '予算単位';
COMMENT ON COLUMN C_S501D.BUDGET_GROUP_SHORT IS '予算単位略名';
COMMENT ON COLUMN C_S501D.FREE_SPACE IS 'あき';
COMMENT ON COLUMN C_S501D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S501D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S501D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S501D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S501D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S501D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S501D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S501D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S501D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S501D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S501D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S501D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S501D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S501D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S501D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S501D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S501D
    ADD CONSTRAINT PK_C_S501D PRIMARY KEY (JOB_NO,FILE_NAME,RECORD_SEQ)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

