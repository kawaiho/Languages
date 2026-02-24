------------------------------------------------------------------
--  ***** テーブル作成用SQLスクリプト(DLL) *****
-- 【テーブル名】
-- 　　日本語名　　：TOPICS受入履歴
-- 　　英名（実名）：C_S203D
--                                   2018/04/12(Thu) 18:03:02
------------------------------------------------------------------

/*****************************************************************
-- 以下は「CREATE TABLE～」文(バックアップ作成)です。【実テーブル名_BACK】
CREATE TABLE C_S203D_BACK AS SELECT * FROM C_S203D
;
*****************************************************************/

/*****************************************************************
-- 以下は「DROP TABLE～」文です。
DROP TABLE C_S203D CASCADE CONSTRAINTS
;
*****************************************************************/

--以下は「CREATE TABLE～」文です。
CREATE TABLE C_S203D (
    JOB_NO                          VARCHAR2(10) DEFAULT ' '  NOT NULL ,    -- TOPICS送受信管理NO
    FILE_NAME                       VARCHAR2(60) DEFAULT ' '  NOT NULL ,    -- ファイル名
    RECORD_SEQ                      NUMBER(4) DEFAULT 0  NOT NULL ,         -- 明細番号
    CCN                             VARCHAR2(6) DEFAULT ' ' ,               -- 会社コード
    MAS_LOC                         VARCHAR2(3) DEFAULT ' ' ,               -- マスタLOC
    LOCATION                        VARCHAR2(8) DEFAULT ' ' ,               -- 受入ロケーション
    BIN                             VARCHAR2(8) DEFAULT ' ' ,               -- 受入棚
    BUDGET_GROUP                    VARCHAR2(8) DEFAULT ' ' ,               -- 予算単位
    RECV                            VARCHAR2(2) DEFAULT ' ' ,               -- 受入
    ITEM                            VARCHAR2(30) DEFAULT ' ' ,              -- 品番
    REVISION                        VARCHAR2(6) DEFAULT ' ' ,               -- 版数
    VENDOR                          VARCHAR2(10) DEFAULT ' ' ,              -- 仕入先
    VEN_LOC                         VARCHAR2(6) DEFAULT ' ' ,               -- 仕入先LOC
    PUR_LOC                         VARCHAR2(6) DEFAULT ' ' ,               -- 購買LOC
    POSTING_DATE                    DATE ,                                  -- 受入日
    BUY_QTY                         NUMBER(15,4) DEFAULT 0 ,                -- 購買数
    BUY_UM                          VARCHAR2(2) DEFAULT ' ' ,               -- 購買単位
    STOCK_UM                        VARCHAR2(2) DEFAULT ' ' ,               -- 在庫単位
    PEVE_ORDER_NUM                  VARCHAR2(5) DEFAULT ' ' ,               -- 伝票番号
    RECV_PROCESS_DATE               DATE ,                                  -- 受入処理日付
    RECV_PROCESS_ID                 VARCHAR2(8) DEFAULT ' ' ,               -- 受入プロセスID
    RECV_SEQ_NO                     VARCHAR2(4) DEFAULT ' ' ,               -- 受入明細番号
    RECV_RES_CODE                   VARCHAR2(5) DEFAULT ' ' ,               -- 受入処理結果コード
    RECV_NO                         VARCHAR2(17) DEFAULT ' ' ,              -- 受入No
    RECV_JOB_NO                     VARCHAR2(10) DEFAULT ' ' ,              -- ジョブNo
    RECV_RECORD_SEQ                 NUMBER(6) DEFAULT 0 ,                   -- 順序番号
    PUR_CCN                         VARCHAR2(6) DEFAULT ' ' ,               -- 購買CCN
    PO_NUM                          VARCHAR2(20) DEFAULT ' ' ,              -- 購買オーダ
    PO_LINE                         VARCHAR2(4) DEFAULT ' ' ,               -- 購買ライン
    PO_DEL_NUM                      VARCHAR2(3) DEFAULT ' ' ,               -- 納入ライン
    DELV_NUM                        VARCHAR2(3) DEFAULT ' ' ,               -- 納入便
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
    STORAGE ( INITIAL 2725K NEXT 273K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

COMMENT ON TABLE C_S203D IS 'TOPICS受入履歴';

COMMENT ON COLUMN C_S203D.JOB_NO IS 'TOPICS送受信管理NO';
COMMENT ON COLUMN C_S203D.FILE_NAME IS 'ファイル名';
COMMENT ON COLUMN C_S203D.RECORD_SEQ IS '明細番号';
COMMENT ON COLUMN C_S203D.CCN IS '会社コード';
COMMENT ON COLUMN C_S203D.MAS_LOC IS 'マスタLOC';
COMMENT ON COLUMN C_S203D.LOCATION IS '受入ロケーション';
COMMENT ON COLUMN C_S203D.BIN IS '受入棚';
COMMENT ON COLUMN C_S203D.BUDGET_GROUP IS '予算単位';
COMMENT ON COLUMN C_S203D.RECV IS '受入';
COMMENT ON COLUMN C_S203D.ITEM IS '品番';
COMMENT ON COLUMN C_S203D.REVISION IS '版数';
COMMENT ON COLUMN C_S203D.VENDOR IS '仕入先';
COMMENT ON COLUMN C_S203D.VEN_LOC IS '仕入先LOC';
COMMENT ON COLUMN C_S203D.PUR_LOC IS '購買LOC';
COMMENT ON COLUMN C_S203D.POSTING_DATE IS '受入日';
COMMENT ON COLUMN C_S203D.BUY_QTY IS '購買数';
COMMENT ON COLUMN C_S203D.BUY_UM IS '購買単位';
COMMENT ON COLUMN C_S203D.STOCK_UM IS '在庫単位';
COMMENT ON COLUMN C_S203D.PEVE_ORDER_NUM IS '伝票番号';
COMMENT ON COLUMN C_S203D.RECV_PROCESS_DATE IS '受入処理日付';
COMMENT ON COLUMN C_S203D.RECV_PROCESS_ID IS '受入プロセスID';
COMMENT ON COLUMN C_S203D.RECV_SEQ_NO IS '受入明細番号';
COMMENT ON COLUMN C_S203D.RECV_RES_CODE IS '受入処理結果コード';
COMMENT ON COLUMN C_S203D.RECV_NO IS '受入No';
COMMENT ON COLUMN C_S203D.RECV_JOB_NO IS 'ジョブNo';
COMMENT ON COLUMN C_S203D.RECV_RECORD_SEQ IS '順序番号';
COMMENT ON COLUMN C_S203D.PUR_CCN IS '購買CCN';
COMMENT ON COLUMN C_S203D.PO_NUM IS '購買オーダ';
COMMENT ON COLUMN C_S203D.PO_LINE IS '購買ライン';
COMMENT ON COLUMN C_S203D.PO_DEL_NUM IS '納入ライン';
COMMENT ON COLUMN C_S203D.DELV_NUM IS '納入便';
COMMENT ON COLUMN C_S203D.USER_ALPHA1 IS 'ユーザ英字１';
COMMENT ON COLUMN C_S203D.USER_ALPHA2 IS 'ユーザ英字２';
COMMENT ON COLUMN C_S203D.USER_ALPHA3 IS 'ユーザ英字３';
COMMENT ON COLUMN C_S203D.USER_NUM1 IS 'ユーザ数字１';
COMMENT ON COLUMN C_S203D.USER_NUM2 IS 'ユーザ数字２';
COMMENT ON COLUMN C_S203D.USER_NUM3 IS 'ユーザ数字３';
COMMENT ON COLUMN C_S203D.USER_DATE IS 'ユーザ日付';
COMMENT ON COLUMN C_S203D.USER_TIME IS 'ユーザ時間';
COMMENT ON COLUMN C_S203D.LOCK_DATE IS 'タイムスタンプ日付';
COMMENT ON COLUMN C_S203D.LOCK_TIME IS 'タイムスタンプ時刻';
COMMENT ON COLUMN C_S203D.INSERT_DTM IS 'データ登録日時';
COMMENT ON COLUMN C_S203D.INSERT_PROGRAM IS 'データ登録元プログラム';
COMMENT ON COLUMN C_S203D.INSERT_ID IS 'データ登録元リソース';
COMMENT ON COLUMN C_S203D.UPDATE_DTM IS 'データ更新日時';
COMMENT ON COLUMN C_S203D.UPDATE_PROGRAM IS 'データ更新元プログラム';
COMMENT ON COLUMN C_S203D.UPDATE_ID IS 'データ更新元リソース';

--以下は「ALTER TABLE～(プライマリーキー追加）」文です。
ALTER TABLE C_S203D
    ADD CONSTRAINT PK_C_S203D PRIMARY KEY (JOB_NO,FILE_NAME,RECORD_SEQ)
    USING INDEX
    PCTFREE 10
    TABLESPACE DATA1
    STORAGE ( INITIAL 256K NEXT 256K MINEXTENTS 1 MAXEXTENTS UNLIMITED PCTINCREASE 0 )
;

