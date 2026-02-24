------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：製造締後収支差分
-- 　　英名（実名）：C_E231D
--                                   2017/10/20(Fri) 09:27:26
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_E231D_BACK AS SELECT * FROM C_E231D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_E231D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_E231D (
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    YM                              VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 年月
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 予算単位コード
    MOD_NO                          NUMBER(8) DEFAULT 0  NOT NULL ,         -- 変更NO
    MOD_CLASS                       VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 変更区分
    FUNCTION_                       VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- 工程コード
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    ITEM_TYPE                       VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- 品種タイプ
    CUS_BUY_LOC                     VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 顧客品目番号
    CUS_REV                         VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 顧客品目版数
    CAR                             VARCHAR2(20) DEFAULT ' '  NOT NULL ,    -- 車種コード
    BIND_QTY                        NUMBER(4) DEFAULT 0  NOT NULL ,         -- 拘束数
    FISCAL_YEAR                     NUMBER(4) DEFAULT 0 ,                   -- 年度
    BUDGET_GROUP_NAME               VARCHAR2(50) DEFAULT ' ' ,              -- 予算単位名
    MAS_LOC                         VARCHAR2(3) DEFAULT ' ' ,               -- マスタロケーション
    MAS_LOC_DESCRIPTION             VARCHAR2(50) DEFAULT ' ' ,              -- 工場名
    ZONE_CD                         VARCHAR2(4) DEFAULT ' ' ,               -- ゾーンコード
    ZONE_NAME                       VARCHAR2(50) DEFAULT ' ' ,              -- ゾーン名
    ITEM_DESCRIPTION                VARCHAR2(50) DEFAULT ' ' ,              -- 品名
    POPULAR_NAME                    VARCHAR2(50) DEFAULT ' ' ,              -- 通称
    BUY_UM                          VARCHAR2(2) DEFAULT ' ' ,               -- 購買単位
    LASTMON_STOCK_QTY               NUMBER(13,4) DEFAULT 0 ,                -- 前月在庫数
    GOOD_PROD_QTY                   NUMBER(13,4) DEFAULT 0 ,                -- 良品生産数
    TOTAL_PROD_QTY                  NUMBER(13,4) DEFAULT 0 ,                -- 総生産数
    ACCEPTANCE_QTY                  NUMBER(13,4) DEFAULT 0 ,                -- 引受数
    QUALITY_LOSS_QTY                NUMBER(13,4) DEFAULT 0 ,                -- 品質確認ロス数
    FUNCTION_LOSS_QTY               NUMBER(13,4) DEFAULT 0 ,                -- 工程ロス数
    DEFECT_QTY                      NUMBER(13,4) DEFAULT 0 ,                -- 不良数
    TRANS_ISSUE_QTY                 NUMBER(13,4) DEFAULT 0 ,                -- 振替出庫数
    MOVE_ISSUE_QTY                  NUMBER(13,4) DEFAULT 0 ,                -- 移動出庫数
    DELIVERY_QTY                    NUMBER(13,4) DEFAULT 0 ,                -- 引渡し数
    CONSUMPTION                     NUMBER(13,4) DEFAULT 0 ,                -- 消費
    THEORY_STOCK_QTY                NUMBER(13,4) DEFAULT 0 ,                -- 理論在庫数
    RESERVE_STOCK_QTY               NUMBER(13,4) DEFAULT 0 ,                -- 保留在庫数
    GOOD_STOCK_QTY                  NUMBER(13,4) DEFAULT 0 ,                -- 良品在庫数
    DISP_ORDER                      NUMBER(5) DEFAULT 0 ,                   -- 表示順
    COST_LINK_BUDGET_GROUP          VARCHAR2(8) DEFAULT ' ' ,               -- 原価連携予算単位コード
    PROC_TOTAL_QTY                  NUMBER(13,4) DEFAULT 0 ,                -- 仕掛総生産数
    COMP_QTY                        NUMBER(16,7) DEFAULT 0 ,                -- 員数
    STANDARD_MONOMER                NUMBER(16,7) DEFAULT 0 ,                -- 基準単量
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
    STORAGE ( INITIAL 2208K NEXT 221K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_E231D IS '製造締後収支差分';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_E231D
    ADD CONSTRAINT PK_C_E231D PRIMARY KEY (CCN,YM,BUDGET_GROUP,MOD_NO,MOD_CLASS,FUNCTION_,ITEM,REVISION,ITEM_TYPE,CUS_BUY_LOC,CUS_REV,CAR,BIND_QTY)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA01
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

