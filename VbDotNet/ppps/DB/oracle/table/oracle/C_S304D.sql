------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：手配マスタ累積ワーク
-- 　　英名（実名）：C_S304D
--                                   2018/04/12(Thu) 18:03:12
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S304D_BACK AS SELECT * FROM C_S304D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S304D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S304D (
    PROCESS_ID                      VARCHAR2(8) DEFAULT ' '  NOT NULL ,     -- プロセスID
    CCN                             VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 会社コード
    VENDOR                          VARCHAR2(5) DEFAULT ' '  NOT NULL ,     -- 仕入先コード
    VEN_LOC                         VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 仕入先LOC
    FACTORY_DIV                     VARCHAR2(1) DEFAULT ' '  NOT NULL ,     -- 仕入先工区
    RECV                            VARCHAR2(2) DEFAULT ' '  NOT NULL ,     -- 受入
    SHIP_LOC                        VARCHAR2(3) DEFAULT ' '  NOT NULL ,     -- 出荷場
    PARENT_ITEM                     VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 親品目
    PARENT_REVISION                 VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 親版数
    ITEM                            VARCHAR2(30) DEFAULT ' '  NOT NULL ,    -- 品目
    REVISION                        VARCHAR2(6) DEFAULT ' '  NOT NULL ,     -- 版数
    EFFBEG_DATE                     DATE  NOT NULL ,                        -- 適用開始日
    EFFEND_DATE                     DATE ,                                  -- 適用終了日
    ORDER_TYPE                      VARCHAR2(1) DEFAULT ' ' ,               -- 手配区分
    SAFE_FACT                       NUMBER(3,1) DEFAULT 0 ,                 -- 安全係数
    RUIBETSU                        VARCHAR2(2) DEFAULT ' ' ,               -- 類別
    TMC_UNIF_NUM                    VARCHAR2(4) DEFAULT ' ' ,               -- TMC背番号
    UNIF_NUM                        VARCHAR2(4) DEFAULT ' ' ,               -- 背番号
    ITEM_NAME                       VARCHAR2(30) DEFAULT ' ' ,              -- 品名
    ACM_QTY                         NUMBER(15,4) DEFAULT 0 ,                -- 収容数
    BOX_TYPE                        VARCHAR2(5) DEFAULT ' ' ,               -- 箱種
    BOX_CAPACITY                    NUMBER(5,0) DEFAULT 0 ,                 -- 箱容積
    PAYEE                           VARCHAR2(5) DEFAULT ' ' ,               -- 支払先
    PAYEE_FACTORY_DIV               VARCHAR2(1) DEFAULT ' ' ,               -- 支払先工区
    DELV                            VARCHAR2(5) DEFAULT ' ' ,               -- 納入先
    DELV_FACTORY_DIV                VARCHAR2(1) DEFAULT ' ' ,               -- 納入先工区
    ADDRESS                         VARCHAR2(10) DEFAULT ' ' ,              -- 所番地
    DELIV_COURSE                    VARCHAR2(1) DEFAULT ' ' ,               -- 搬入コース
    TOPICS_CUST_SUPPLIED            VARCHAR2(2) DEFAULT ' ' ,               -- TOPICS自支給区分
    DELV_TYPE                       VARCHAR2(1) DEFAULT ' ' ,               -- 納入区分
    KAN_ADJ_DIV                     NUMBER(1,0) DEFAULT 0 ,                 -- かん調整区分
    CUT_FLG                         VARCHAR2(1) DEFAULT ' ' ,               -- 打切・設定変更フラグ
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' ' ,               -- 予算単位コード
    MENT_DIV                        NUMBER(1,0) DEFAULT 0 ,                 -- メンテナンス区分
    LINK_DATE                       DATE ,                                  -- TOPICS連携日
    MAS_LOC                         VARCHAR2(3) DEFAULT ' ' ,               -- マスタロケーション
    BOM_KEY                         VARCHAR2(120) DEFAULT ' ' ,             -- 構成順
    REF_BUDGET_GRUP                 VARCHAR2(8) DEFAULT ' ' ,               -- 参照元予算単位コード
    NOTSET_FLG                      VARCHAR2(1) DEFAULT ' ' ,               -- 未設定フラグ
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
    STORAGE ( INITIAL 9229K NEXT 923K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S304D IS '手配マスタ累積ワーク';

COMMENT ON COLUMN C_S304D.PROCESS_ID IS 'プロセスID';
COMMENT ON COLUMN C_S304D.CCN IS '会社コード';
COMMENT ON COLUMN C_S304D.VENDOR IS '仕入先コード';
COMMENT ON COLUMN C_S304D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S304D.FACTORY_DIV IS '仕入先工区';
COMMENT ON COLUMN C_S304D.RECV IS '受入';
COMMENT ON COLUMN C_S304D.SHIP_LOC IS '出荷場';
COMMENT ON COLUMN C_S304D.PARENT_ITEM IS '親品目';
COMMENT ON COLUMN C_S304D.PARENT_REVISION IS '親版数';
COMMENT ON COLUMN C_S304D.ITEM IS '品目';
COMMENT ON COLUMN C_S304D.REVISION IS '版数';
COMMENT ON COLUMN C_S304D.EFFBEG_DATE IS '適用開始日';
COMMENT ON COLUMN C_S304D.EFFEND_DATE IS '適用終了日';
COMMENT ON COLUMN C_S304D.ORDER_TYPE IS '手配区分';
COMMENT ON COLUMN C_S304D.SAFE_FACT IS '安全係数';
COMMENT ON COLUMN C_S304D.RUIBETSU IS '類別';
COMMENT ON COLUMN C_S304D.TMC_UNIF_NUM IS 'TMC背番号';
COMMENT ON COLUMN C_S304D.UNIF_NUM IS '背番号';
COMMENT ON COLUMN C_S304D.ITEM_NAME IS '品名';
COMMENT ON COLUMN C_S304D.ACM_QTY IS '収容数';
COMMENT ON COLUMN C_S304D.BOX_TYPE IS '箱種';
COMMENT ON COLUMN C_S304D.BOX_CAPACITY IS '箱容積';
COMMENT ON COLUMN C_S304D.PAYEE IS '支払先';
COMMENT ON COLUMN C_S304D.PAYEE_FACTORY_DIV IS '支払先工区';
COMMENT ON COLUMN C_S304D.DELV IS '納入先';
COMMENT ON COLUMN C_S304D.DELV_FACTORY_DIV IS '納入先工区';
COMMENT ON COLUMN C_S304D.ADDRESS IS '所番地';
COMMENT ON COLUMN C_S304D.DELIV_COURSE IS '搬入コース';
COMMENT ON COLUMN C_S304D.TOPICS_CUST_SUPPLIED IS 'TOPICS自支給区分';
COMMENT ON COLUMN C_S304D.DELV_TYPE IS '納入区分';
COMMENT ON COLUMN C_S304D.KAN_ADJ_DIV IS 'かん調整区分';
COMMENT ON COLUMN C_S304D.CUT_FLG IS '打切・設定変更フラグ';
COMMENT ON COLUMN C_S304D.BUDGET_GROUP IS '予算単位コード';
COMMENT ON COLUMN C_S304D.MENT_DIV IS 'メンテナンス区分';
COMMENT ON COLUMN C_S304D.LINK_DATE IS 'TOPICS連携日';
COMMENT ON COLUMN C_S304D.MAS_LOC IS 'マスタロケーション';
COMMENT ON COLUMN C_S304D.BOM_KEY IS '構成順';
COMMENT ON COLUMN C_S304D.REF_BUDGET_GRUP IS '参照元予算単位コード';
COMMENT ON COLUMN C_S304D.NOTSET_FLG IS '未設定フラグ';
COMMENT ON COLUMN C_S304D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S304D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S304D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S304D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S304D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S304D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S304D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S304D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S304D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S304D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S304D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S304D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S304D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S304D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S304D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S304D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S304D
    ADD CONSTRAINT PK_C_S304D PRIMARY KEY (PROCESS_ID,CCN,VENDOR,VEN_LOC,FACTORY_DIV,RECV,SHIP_LOC,PARENT_ITEM,PARENT_REVISION,ITEM,REVISION,EFFBEG_DATE)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

