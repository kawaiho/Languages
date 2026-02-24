------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：作業日報完成実績情報（円筒・組立）
-- 　　英名（実名）：C_U230D
--                                   2015/07/01(Wed) 17:09:26
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_U230D_BACK AS SELECT * FROM C_U230D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_U230D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_U230D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 予算単位コード
    FUNCTION_                       VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 工程コード
    LINE                            VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- ラインコード
    TYPE_SEQ                        NUMBER(11,4) DEFAULT 0  NOT NULL ,      -- 品種コード順序
    PROD_DATE                       DATE  NOT NULL ,                        -- 生産日
    ITEM_TYPE                       VARCHAR2(3) DEFAULT ' ' ,               -- 品種
    CUS_BUY_LOC                     VARCHAR2(30) DEFAULT ' ' ,              -- 顧客品目番号
    CUS_REV                         VARCHAR2(6) DEFAULT ' ' ,               -- 顧客品目版数
    ITEM                            VARCHAR2(30) DEFAULT ' ' ,              -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' ' ,               -- 版数
    DESTINATION                     VARCHAR2(2) DEFAULT ' ' ,               -- 仕向地
    SERIAL                          VARCHAR2(50) DEFAULT ' ' ,              -- シリアルNo
    ACT_QTY                         NUMBER(11,4) DEFAULT 0 ,                -- 実績数量
    ISSUE_QTY                       NUMBER(11,4) DEFAULT 0 ,                -- 出庫数
    OH_QTY                          NUMBER(11,4) DEFAULT 0 ,                -- 現在庫数量
    AUTH_NAME                       VARCHAR2(35) DEFAULT ' ' ,              -- 発行者名
    CONF_NAME                       VARCHAR2(35) DEFAULT ' ' ,              -- 確認者名
    OTHER_QTY01                     NUMBER(11,4) DEFAULT 0 ,                -- その他数量01
    OTHER_QTY02                     NUMBER(11,4) DEFAULT 0 ,                -- その他数量02
    OTHER_QTY03                     NUMBER(11,4) DEFAULT 0 ,                -- その他数量03
    OTHER_QTY04                     NUMBER(11,4) DEFAULT 0 ,                -- その他数量04
    OTHER_QTY05                     NUMBER(11,4) DEFAULT 0 ,                -- その他数量05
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
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' ' ,              -- データ更新元リソース
    DBS_STATUS                      VARCHAR2(2) DEFAULT ' ' ,               -- DBSステータス
    DBS_CREATE_USER                 VARCHAR2(60) DEFAULT ' ' ,              -- DBS登録ユーザ
    DBS_CREATE_DATE                 VARCHAR2(30) DEFAULT ' ' ,              -- DBS登録日時
    DBS_UPDATE_USER                 VARCHAR2(60) DEFAULT ' ' ,              -- DBS更新ユーザ
    DBS_UPDATE_DATE                 VARCHAR2(30) DEFAULT ' '                -- DBS更新日時
    )
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA01
    STORAGE ( INITIAL 15137K NEXT 1514K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_U230D IS '作業日報完成実績情報（円筒・組立）';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_U230D
    ADD CONSTRAINT PK_C_U230D PRIMARY KEY (CCN,BUDGET_GROUP,FUNCTION_,LINE,TYPE_SEQ,PROD_DATE)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA01
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

