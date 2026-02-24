------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：PROFOURS生産計画IF
-- 　　英名（実名）：C_S502D
--                                   2018/04/12(Thu) 18:03:14
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S502D_BACK AS SELECT * FROM C_S502D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S502D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S502D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 予算単位コード
    PLAN_YYYYMM                     VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 年月
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品番
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    PLAN_DAY_NUM1                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（1日)
    PLAN_DAY_NUM2                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（2日)
    PLAN_DAY_NUM3                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（3日)
    PLAN_DAY_NUM4                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（4日)
    PLAN_DAY_NUM5                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（5日)
    PLAN_DAY_NUM6                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（6日)
    PLAN_DAY_NUM7                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（7日)
    PLAN_DAY_NUM8                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（8日)
    PLAN_DAY_NUM9                   NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（9日)
    PLAN_DAY_NUM10                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（10日)
    PLAN_DAY_NUM11                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（11日)
    PLAN_DAY_NUM12                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（12日)
    PLAN_DAY_NUM13                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（13日)
    PLAN_DAY_NUM14                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（14日)
    PLAN_DAY_NUM15                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（15日)
    PLAN_DAY_NUM16                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（16日)
    PLAN_DAY_NUM17                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（17日)
    PLAN_DAY_NUM18                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（18日)
    PLAN_DAY_NUM19                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（19日)
    PLAN_DAY_NUM20                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（20日)
    PLAN_DAY_NUM21                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（21日)
    PLAN_DAY_NUM22                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（22日)
    PLAN_DAY_NUM23                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（23日)
    PLAN_DAY_NUM24                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（24日)
    PLAN_DAY_NUM25                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（25日)
    PLAN_DAY_NUM26                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（26日)
    PLAN_DAY_NUM27                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（27日)
    PLAN_DAY_NUM28                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（28日)
    PLAN_DAY_NUM29                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（29日)
    PLAN_DAY_NUM30                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（30日)
    PLAN_DAY_NUM31                  NUMBER(5,0) DEFAULT 0 ,                 -- 計画数（31日)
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
    STORAGE ( INITIAL 69727K NEXT 6973K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S502D IS 'PROFOURS生産計画IF';

COMMENT ON COLUMN C_S502D.CCN IS '会社コード';
COMMENT ON COLUMN C_S502D.BUDGET_GROUP IS '予算単位コード';
COMMENT ON COLUMN C_S502D.PLAN_YYYYMM IS '年月';
COMMENT ON COLUMN C_S502D.ITEM IS '品番';
COMMENT ON COLUMN C_S502D.REVISION IS '版数';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM1 IS '計画数（1日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM2 IS '計画数（2日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM3 IS '計画数（3日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM4 IS '計画数（4日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM5 IS '計画数（5日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM6 IS '計画数（6日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM7 IS '計画数（7日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM8 IS '計画数（8日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM9 IS '計画数（9日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM10 IS '計画数（10日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM11 IS '計画数（11日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM12 IS '計画数（12日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM13 IS '計画数（13日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM14 IS '計画数（14日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM15 IS '計画数（15日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM16 IS '計画数（16日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM17 IS '計画数（17日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM18 IS '計画数（18日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM19 IS '計画数（19日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM20 IS '計画数（20日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM21 IS '計画数（21日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM22 IS '計画数（22日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM23 IS '計画数（23日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM24 IS '計画数（24日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM25 IS '計画数（25日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM26 IS '計画数（26日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM27 IS '計画数（27日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM28 IS '計画数（28日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM29 IS '計画数（29日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM30 IS '計画数（30日)';
COMMENT ON COLUMN C_S502D.PLAN_DAY_NUM31 IS '計画数（31日)';
COMMENT ON COLUMN C_S502D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S502D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S502D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S502D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S502D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S502D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S502D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S502D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S502D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S502D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S502D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S502D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S502D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S502D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S502D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S502D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S502D
    ADD CONSTRAINT PK_C_S502D PRIMARY KEY (CCN,BUDGET_GROUP,PLAN_YYYYMM,ITEM,REVISION)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

