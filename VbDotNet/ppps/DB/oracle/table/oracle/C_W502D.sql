------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：会計連携中間ワーク
-- 　　英名（実名）：C_W502D
--                                   2014/08/21(Thu) 14:02:12
------------------------------------------------------------------

--以下は「DROP TABLE～」文です。すでに既存のテーブルがあれば使用。新規のときは無視。
DROP TABLE C_W502D CASCADE CONSTRAINTS
;

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_W502D (
    YM                              VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 年月
    DATA_TYPE                       VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- データ種別
    SOURCE_TABLE                    VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- 取得元
    MAKE                            VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 内作
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    AREA_BUDGET_GROUP               VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 地区
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 予算単位
    XFER_BUDGET_GROUP               VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 相手予算単位
    MAS_LOC                         VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- マスターロケーション
    LOCATION                        VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- ロケーション
    BIN                             VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 棚
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    REASON                          VARCHAR2(4) DEFAULT ' '  NOT NULL ,     -- 理由
    IN_OUT_CODE                     NUMBER(2) DEFAULT 0  NOT NULL ,         -- 入出庫コード
    PROJECT_CD                      VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- プロジェクトコード
    XFER_PROJECT_CD                 VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 相手先プロジェクトコード
    REC_ISS_NO                      VARCHAR2(19) DEFAULT ' '  NOT NULL ,    -- 入出庫履歴
    MOVE_TKT_NUM                    VARCHAR2(20) DEFAULT ' '  NOT NULL ,    -- 移動チケット番号
    FUNCTION_                       VARCHAR2(8) DEFAULT ' ' NOT NULL ,      -- 工程
    QUANTITY                        NUMBER(15,4) DEFAULT 0 ,                -- 数量
    COST1                           NUMBER(15,4) DEFAULT 0 ,                -- 標準原価
    COST2                           NUMBER(15,4) DEFAULT 0 ,                -- 標準原価（労務費）
    COST3                           NUMBER(15,4) DEFAULT 0 ,                -- 標準原価（間接費）
    CURRENCY1                       NUMBER(15,4) DEFAULT 0 ,                -- 金額
    CURRENCY2                       NUMBER(15,4) DEFAULT 0 ,                -- 金額（労務費）
    CURRENCY3                       NUMBER(15,4) DEFAULT 0 ,                -- 金額（間接費）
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
    UPDATE_ID                       VARCHAR2(20) DEFAULT ' '                -- データ更新元リソース
    )
    PCTFREE 10 PCTUSED 40
    TABLESPACE DATA01
    STORAGE ( INITIAL 404090K NEXT 40409K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_W502D IS '会計連携中間ワーク';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_W502D
    ADD CONSTRAINT PK_C_W502D PRIMARY KEY (YM,DATA_TYPE,SOURCE_TABLE,MAKE,CCN,AREA_BUDGET_GROUP,BUDGET_GROUP,XFER_BUDGET_GROUP,MAS_LOC,LOCATION,BIN,ITEM,REVISION,REASON,IN_OUT_CODE,PROJECT_CD,XFER_PROJECT_CD,REC_ISS_NO,MOVE_TKT_NUM,FUNCTION_)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA01
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

