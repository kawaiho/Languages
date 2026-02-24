using System;

namespace Pevewap.Core.Const
{
    /// <summary>
    /// システム定数
    /// </summary>
    public static partial class SystemConst
    {

        /// <summary>
        /// メッセージレベル
        /// </summary>
        public static class MESSAGE_LEVEL
        {
            /// <summary>
            /// 情報メッセージ
            /// </summary>
            public const string INF = "I";
            /// <summary>
            /// 警告メッセージ
            /// </summary>
            public const string WRN = "W";
            /// <summary>
            /// エラーメッセージ
            /// </summary>
            public const string ERR = "E";
            /// <summary>
            /// 問合せメッセージ
            /// </summary>
            public const string QRY = "Q";
        }

        /// <summary>
        /// メッセージID
        /// </summary>
        public static class MESSAGE_ID
        {
            #region "情報メッセージ (I)"

            /// <summary>
            /// 正常終了しました。
            /// </summary>
            public const string I0002 = "I0002";
            /// <summary>
            /// エラーデータがあります。エラーデータ一覧を確認してください。
            /// </summary>
            public const string I0003 = "I0003";
            /// <summary>
            /// 発注データの登録が完了しました。
            /// </summary>
            public const string I0004 = "I0004";
            /// <summary>
            /// 発注確定処理が完了しました。
            /// </summary>
            public const string I0005 = "I0005";
            /// <summary>
            /// ダウンロードが完了しました。
            /// </summary>
            public const string I0006 = "I0006";
            /// <summary>
            /// 処理が完了しました。
            /// </summary>
            public const string I0007 = "I0007";
            /// <summary>
            /// 追加しました。
            /// </summary>
            public const string I0008 = "I0008";
            /// <summary>
            /// 変更しました。
            /// </summary>
            public const string I0009 = "I0009";
            /// <summary>
            /// 削除しました。
            /// </summary>
            public const string I0010 = "I0010";
            /// <summary>
            /// 登録しました。
            /// </summary>
            public const string I0011 = "I0011";
            /// <summary>
            /// ダウンロードしました。
            /// </summary>
            public const string I0012 = "I0012";
            /// <summary>
            /// 印刷しました。
            /// </summary>
            public const string I0013 = "I0013";
            /// <summary>
            /// 発注確定エラーがあります。エラーリストを確認してください。
            /// </summary>
            public const string I0014 = "I0014";
            /// <summary>
            /// 購入実績データの登録が完了しました。
            /// </summary>
            public const string I0015 = "I0015";
            /// <summary>
            /// 選択された調達担当の警告データはありません。
            /// </summary>
            public const string I0016 = "I0016";
            /// <summary>
            /// 出庫処理が完了しました。
            /// </summary>
            public const string I0017 = "I0017";
            /// <summary>
            /// 受入処理が完了しました。
            /// </summary>
            public const string I0018 = "I0018";
            /// <summary>
            /// 実数管理品現品票を印刷しました。確認してください。
            /// </summary>
            public const string I0019 = "I0019";
            /// <summary>
            /// 材料振替処理が完了しました。
            /// </summary>
            public const string I0020 = "I0020";
            /// <summary>
            /// 顧客支給品決定処理が完了しました。
            /// </summary>
            public const string I0021 = "I0021";
            /// <summary>
            /// HHTデータ取込が完了しました。
            /// </summary>
            public const string I0022 = "I0022";
            /// <summary>
            /// 棚卸取消処理が完了しました。
            /// </summary>
            public const string I0023 = "I0023";
            /// <summary>
            /// 棚卸入力データの登録が完了しました。
            /// </summary>
            public const string I0024 = "I0024";
            /// <summary>
            /// 棚卸原票の発行が完了しました。
            /// </summary>
            public const string I0025 = "I0025";
            /// <summary>
            /// 白票を追加しました。
            /// </summary>
            public const string I0026 = "I0026";
            /// <summary>
            /// 在庫更新処理が完了しました。
            /// </summary>
            public const string I0027 = "I0027";
            /// <summary>
            /// 原価繰越を起動しました。
            /// </summary>
            public const string I0028 = "I0028";
            /// <summary>
            /// 「仕入先」は下請法対象のため「納期」「数量」の変更は、行えません。
            /// </summary>
            public const string I0029 = "I0029";
            /// <summary>
            /// 標準単価が設定されていません。標準単価を設定してください。
            /// </summary>
            public const string I0030 = "I0030";
            /// <summary>
            /// 原材料在庫一覧表データ作成処理が完了しました。
            /// </summary>
            public const string I0031 = "I0031";
            /// <summary>
            /// 単価の更新処理が完了しました。
            /// </summary>
            public const string I0032 = "I0032";
            /// <summary>
            /// 承認処理が完了しました。
            /// </summary>
            public const string I0033 = "I0033";
            /// <summary>
            /// 指定した「客先品番」には、複数の品番が設定されています。$CR$品番検索画面で品番を選択してください。
            /// </summary>
            public const string I0034 = "I0034";
            /// <summary>
            /// クリップボードへコピーしました。
            /// </summary>
            public const string I0035 = "I0035";
            /// <summary>
            /// 計画実績差一覧出力処理が完了しました。
            /// </summary>
            public const string I0038 = "I0038";
            /// <summary>
            /// 管理台帳取込処理が完了しました。
            /// </summary>
            public const string I0039 = "I0039";
            /// <summary>
            /// 調達費内訳ダウンロードが完了しました。
            /// </summary>
            public const string I0040 = "I0040";
            /// <summary>
            /// 調達費内訳アップロードが完了しました。
            /// </summary>
            public const string I0041 = "I0041";
            /// <summary>
            /// 入出庫台帳出力処理が完了しました。
            /// </summary>
            public const string I0042 = "I0042";
            /// <summary>
            /// 月度台数一覧出力処理が完了しました。
            /// </summary>
            public const string I0043 = "I0043";
            /// <summary>
            /// エラーが存在します。エラーリストでエラー内容を確認してください。
            /// </summary>
            public const string I0044 = "I0044";
            /// <summary>
            /// 納入計画欄に記載されている「車種」「識別」「受入」に該当する出力データが存在しませんでした。
            /// </summary>
            public const string I0045 = "I0045";
            /// <summary>
            /// 該当の収支表の作成が完了しました。
            /// </summary>
            public const string I0046 = "I0046";
            /// <summary>
            /// 内示差異一覧出力処理が完了しました。
            /// </summary>
            public const string I0047 = "I0047";
            /// <summary>
            /// 「月別合計数」が「収容数」の倍数でなかったため、「月別合計数」を「収容数」の倍数に変更しました。
            /// </summary>
            public const string I0048 = "I0048";
            /// <summary>
            /// 見積依頼書発行が完了しました。
            /// </summary>
            public const string I0049 = "I0049";
            /// <summary>
            /// 見積依頼CSVを出力しました。
            /// </summary>
            public const string I0050 = "I0050";
            /// <summary>
            /// 納入計画欄に記載されている「品番」「受入」に該当する出力データが存在しませんでした。
            /// </summary>
            public const string I0051 = "I0051";
            /// <summary>
            /// {0}件登録されました。
            /// </summary>
            public const string I0061 = "I0061";
            /// <summary>
            /// {0}件更新されました。
            /// </summary>
            public const string I0062 = "I0062";
            /// <summary>
            /// {0}件削除されました。
            /// </summary>
            public const string I0063 = "I0063";

            #endregion

            #region "警告メッセージ (W)"

            /// <summary>
            /// 「会社コード」を入力してください。
            /// </summary>
            public const string W0001 = "W0001";
            /// <summary>
            /// [会社コード]に存在する「会社コード」を入力してください。
            /// </summary>
            public const string W0002 = "W0002";
            /// <summary>
            /// 該当するデータが存在しません。
            /// </summary>
            public const string W0003 = "W0003";
            /// <summary>
            /// 実行するデータの「MRP対象」にチェックして、「今回基準日」に入力してください。
            /// </summary>
            public const string W0004 = "W0004";
            /// <summary>
            /// MRP対象に「今回基準日」を入力してください。
            /// </summary>
            public const string W0005 = "W0005";
            /// <summary>
            /// 実行中または待機のデータが存在するため、ＭＲＰは起動できません。
            /// </summary>
            public const string W0006 = "W0006";
            /// <summary>
            /// 「ロール名」を入力してください。
            /// </summary>
            public const string W0007 = "W0007";
            /// <summary>
            /// 変更する「ロールID」を選択してください。
            /// </summary>
            public const string W0008 = "W0008";
            /// <summary>
            /// 削除する「ロールID」を選択してください。
            /// </summary>
            public const string W0009 = "W0009";
            /// <summary>
            /// 「ロールID」を入力してください。
            /// </summary>
            public const string W0010 = "W0010";
            /// <summary>
            /// 「アクティビティ名」を入力してください。
            /// </summary>
            public const string W0011 = "W0011";
            /// <summary>
            /// 変更する「アクティビティID」を選択してください。
            /// </summary>
            public const string W0012 = "W0012";
            /// <summary>
            /// 削除する「アクティビティID」を選択してください。
            /// </summary>
            public const string W0013 = "W0013";
            /// <summary>
            /// 「アクティビティID」を入力してください。
            /// </summary>
            public const string W0014 = "W0014";
            /// <summary>
            /// 「品番」を入力してください。
            /// </summary>
            public const string W0015 = "W0015";
            /// <summary>
            /// 「版数」を入力してください。
            /// </summary>
            public const string W0016 = "W0016";
            /// <summary>
            /// 「確定期間」には当日以降の日付を入力してください。
            /// </summary>
            public const string W0019 = "W0019";
            /// <summary>
            /// 実行するデータの「確定対象」にチェックして、「今回確定期間」に入力してください。
            /// </summary>
            public const string W0020 = "W0020";
            /// <summary>
            /// 確定対象に「今回確定期間」を入力してください。
            /// </summary>
            public const string W0021 = "W0021";
            /// <summary>
            /// CPO変換エラーリストを発行するデータの「確定対象」にチェックしてください。
            /// </summary>
            public const string W0022 = "W0022";
            /// <summary>
            /// 変更する「ログオンID」を選択してください。
            /// </summary>
            public const string W0024 = "W0024";
            /// <summary>
            /// 削除する「ログオンID」を選択してください。
            /// </summary>
            public const string W0025 = "W0025";
            /// <summary>
            /// 「フェリカID」を登録する場合は、共有アカウントのチェックを外してください。
            /// </summary>
            public const string W0026 = "W0026";
            /// <summary>
            /// 「ログオンID」を入力してください。
            /// </summary>
            public const string W0027 = "W0027";
            /// <summary>
            /// 「ユーザ名」を入力してください。
            /// </summary>
            public const string W0028 = "W0028";
            /// <summary>
            /// 直材／間材の権限をつけてください。
            /// </summary>
            public const string W0031 = "W0031";
            /// <summary>
            /// 生産計画取込ファイルの項目数が正しくありません。
            /// </summary>
            public const string W0032 = "W0032";
            /// <summary>
            /// 「マスタLOC」は半角3文字以下で入力してください。
            /// </summary>
            public const string W0033 = "W0033";
            /// <summary>
            /// 「予算単位」は半角8文字以下で入力してください。
            /// </summary>
            public const string W0034 = "W0034";
            /// <summary>
            /// 「品番」は半角30文字以下で入力してください。
            /// </summary>
            public const string W0035 = "W0035";
            /// <summary>
            /// 「年月」は半角6文字で入力してください。
            /// </summary>
            public const string W0036 = "W0036";
            /// <summary>
            /// 「年月」に存在する年月を入力してください。
            /// </summary>
            public const string W0037 = "W0037";
            /// <summary>
            /// 日ごとの計画数に数値以外が含まれています。数値のみで入力してください。
            /// </summary>
            public const string W0038 = "W0038";
            /// <summary>
            /// 「登録日付」を入力してください。
            /// </summary>
            public const string W0039 = "W0039";
            /// <summary>
            /// 「登録日付」の期間の大小関係を正しく入力してください。
            /// </summary>
            public const string W0040 = "W0040";
            /// <summary>
            /// 「保存場所」を入力してください。
            /// </summary>
            public const string W0041 = "W0041";
            /// <summary>
            /// 「保存場所」に入力したディレクトリが見つかりません。「保存場所」を変更してください。
            /// </summary>
            public const string W0042 = "W0042";
            /// <summary>
            /// 「保存場所」に拡張子が入力されていません。拡張子を入力してください。
            /// </summary>
            public const string W0043 = "W0043";
            /// <summary>
            /// [日ごとの計画数]は7桁以下で入力してください。
            /// </summary>
            public const string W0044 = "W0044";
            /// <summary>
            /// 「取込ファイル」で指定されたファイルが存在しません。
            /// </summary>
            public const string W0045 = "W0045";
            /// <summary>
            /// [仕入先マスタ]に存在する「仕入先コード」を入力してください。
            /// </summary>
            public const string W0046 = "W0046";
            /// <summary>
            /// [日ごとの計画数]は整数で入力してください。
            /// </summary>
            public const string W0047 = "W0047";
            /// <summary>
            /// [日ごとの計画数]の存在しない日付の計画数には0を入力してください。
            /// </summary>
            public const string W0048 = "W0048";
            /// <summary>
            /// [マスタLOC]に存在する「マスタLOC」を入力してください。
            /// </summary>
            public const string W0049 = "W0049";
            /// <summary>
            /// 明細部情報が変更されています。「登録」を行うか、画面を開き直してください。
            /// </summary>
            public const string W0050 = "W0050";
            /// <summary>
            /// 「ログオンID」「ユーザ名」「ユーザカナ名」のいずれか１つを必ず入力してください。
            /// </summary>
            public const string W0051 = "W0051";
            /// <summary>
            /// 「有効開始日」「有効終了日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0052 = "W0052";
            /// <summary>
            /// [予算単位マスタ]に存在する「予算単位」を入力してください。
            /// </summary>
            public const string W0053 = "W0053";
            /// <summary>
            /// メニュー情報を取得できませんでした。$CR$管理者に連絡してください。
            /// </summary>
            public const string W0054 = "W0054";
            /// <summary>
            /// メニュー項目の配置に失敗しました。$CR$管理者に連絡してください。
            /// </summary>
            public const string W0055 = "W0055";
            /// <summary>
            /// 画面遷移に失敗しました。$CR$管理者に連絡してください。
            /// </summary>
            public const string W0056 = "W0056";
            /// <summary>
            /// 「初期メニュー」を入力してください。
            /// </summary>
            public const string W0057 = "W0057";
            /// <summary>
            /// 使用区分が発注停止の品番は指定できません。
            /// </summary>
            public const string W0058 = "W0058";
            /// <summary>
            /// 品目単価が設定されていません。
            /// </summary>
            public const string W0059 = "W0059";
            /// <summary>
            /// 死蔵品目は指定できません。
            /// </summary>
            public const string W0060 = "W0060";
            /// <summary>
            /// [品目マスタ]受入公差が設定されていません。
            /// </summary>
            public const string W0061 = "W0061";
            /// <summary>
            /// 保留購買ロケーションは指定できません。
            /// </summary>
            public const string W0062 = "W0062";
            /// <summary>
            /// 品番、予算単位が[品目予算単位マスタ]に見つかりません。
            /// </summary>
            public const string W0063 = "W0063";
            /// <summary>
            /// 品番が[仕入先売価マスタ]に見つかりません。
            /// </summary>
            public const string W0064 = "W0064";
            /// <summary>
            /// [調達担当]に存在する「調達担当」を入力してください。
            /// </summary>
            public const string W0066 = "W0066";
            /// <summary>
            /// 「注文書発行No」と「購買オーダNo」のどちらか一方を指定してください。
            /// </summary>
            public const string W0067 = "W0067";
            /// <summary>
            /// [品目マスタ]に存在する「品番」「版数」を入力してください。
            /// </summary>
            public const string W0068 = "W0068";
            /// <summary>
            /// 「数量」には1以上の数値を入力してください。
            /// </summary>
            public const string W0069 = "W0069";
            /// <summary>
            /// 「納期」を入力してください。
            /// </summary>
            public const string W0070 = "W0070";
            /// <summary>
            /// 既に登録されている品番です。
            /// </summary>
            public const string W0072 = "W0072";
            /// <summary>
            /// 「発注確定」を行う権限が不足しているため、起動できません。
            /// </summary>
            public const string W0073 = "W0073";
            /// <summary>
            /// 「予算単位グループコード」を入力してください。
            /// </summary>
            public const string W0074 = "W0074";
            /// <summary>
            /// [予算単位マスタ]に存在する「予算単位グループ」を入力してください。
            /// </summary>
            public const string W0075 = "W0075";
            /// <summary>
            /// 発注確定が未処理の明細があります。
            /// </summary>
            public const string W0076 = "W0076";
            /// <summary>
            /// 発注確定済のためエラーリストの出力は出来ません。
            /// </summary>
            public const string W0077 = "W0077";
            /// <summary>
            /// 他の端末で発注確定処理が行われています。
            /// </summary>
            public const string W0078 = "W0078";
            /// <summary>
            /// 変更注文が含まれているため再発行できません。
            /// </summary>
            public const string W0079 = "W0079";
            /// <summary>
            /// ファイルを指定してください。
            /// </summary>
            public const string W0080 = "W0080";
            /// <summary>
            /// 指定されたファイルが存在しません。
            /// </summary>
            public const string W0081 = "W0081";
            /// <summary>
            /// 最終行番号と総行数が一致しません。
            /// </summary>
            public const string W0082 = "W0082";
            /// <summary>
            /// 重複行が存在します。
            /// </summary>
            public const string W0083 = "W0083";
            /// <summary>
            /// 発行対象のいずれかにチェックをしてください。
            /// </summary>
            public const string W0084 = "W0084";
            /// <summary>
            /// 「納品書No」を入力してください。
            /// </summary>
            public const string W0085 = "W0085";
            /// <summary>
            /// 「使用区分」を入力してください。
            /// </summary>
            public const string W0086 = "W0086";
            /// <summary>
            /// 「A/C区分」を入力してください。
            /// </summary>
            public const string W0087 = "W0087";
            /// <summary>
            /// 「検査区分」を入力してください。
            /// </summary>
            public const string W0088 = "W0088";
            /// <summary>
            /// 「購買単位」を入力してください。
            /// </summary>
            public const string W0089 = "W0089";
            /// <summary>
            /// 「最小梱包数」≦「収容数」≦｢発注ロット｣となるよう入力してください。
            /// </summary>
            public const string W0090 = "W0090";
            /// <summary>
            /// 「収容数」は、「最小梱包数」の倍数を入力してください。
            /// </summary>
            public const string W0091 = "W0091";
            /// <summary>
            /// 「発注ロット」は、「収容数」の倍数を入力してください。
            /// </summary>
            public const string W0092 = "W0092";
            /// <summary>
            /// 「納入便比率」の合計を１００％にしてください。
            /// </summary>
            public const string W0093 = "W0093";
            /// <summary>
            /// 「アクティビティID」は、12桁で入力してください。
            /// </summary>
            public const string W0094 = "W0094";
            /// <summary>
            /// 「ロールID」は、12桁で入力してください。
            /// </summary>
            public const string W0095 = "W0095";
            /// <summary>
            /// 入力の「フェリカID」は、既に登録済です。フェリカIDを確認後、再入力してください。
            /// </summary>
            public const string W0096 = "W0096";
            /// <summary>
            /// 「ユーザマスタメンテナンス画面」にてユーザに割当てられているアクティビティを外してからアクティビティを削除してください。
            /// </summary>
            public const string W0097 = "W0097";
            /// <summary>
            /// 「ロールマスタメンテナンス画面」にてロールに割当てられているアクティビティを外してからアクティビティを削除してください。
            /// </summary>
            public const string W0098 = "W0098";
            /// <summary>
            /// 「ユーザマスタメンテナンス画面」にてユーザに割当てられているロールを外してからロールを削除してください。
            /// </summary>
            public const string W0099 = "W0099";
            /// <summary>
            /// Gloviaが起動できませんでした。$CR$起動ファイルが存在しないか、Gloviaクライアントがインストールされていません。$CR$管理者に連絡してください。
            /// </summary>
            public const string W0100 = "W0100";
            /// <summary>
            /// 選択された予算単位のCPOは全て変換されています。
            /// </summary>
            public const string W0102 = "W0102";
            /// <summary>
            /// 「予算単位」を入力してください。
            /// </summary>
            public const string W0103 = "W0103";
            /// <summary>
            /// 削除フラグが立っている品番は指定できません。「品番」を入力し直してください。
            /// </summary>
            public const string W0105 = "W0105";
            /// <summary>
            /// 使用区分が未使用の品番は指定できません。「品番」を入力し直してください。
            /// </summary>
            public const string W0106 = "W0106";
            /// <summary>
            /// 内製品の品番は指定できません。「品番」を入力し直してください。
            /// </summary>
            public const string W0107 = "W0107";
            /// <summary>
            /// 購買単位が未設定の品番は指定できません。購買単位を設定してください。
            /// </summary>
            public const string W0108 = "W0108";
            /// <summary>
            /// [マスタLOC別品目マスタ]または[品目マスタ]に設定されている「仕入先コード」を入力してください。
            /// </summary>
            public const string W0109 = "W0109";
            /// <summary>
            /// [マスタLOC別品目マスタ]または[品目マスタ]に設定されている「調達担当」を入力してください。
            /// </summary>
            public const string W0110 = "W0110";
            /// <summary>
            /// 有効な購買単価が未設定の品番は指定できません。「品番」を入力し直してください。
            /// </summary>
            public const string W0111 = "W0111";
            /// <summary>
            /// 有効な単価が未設定です。顧客支給単価決定後に単価を設定をしてください。
            /// </summary>
            public const string W0112 = "W0112";
            /// <summary>
            /// 「納期」には当日以降を入力してください。
            /// </summary>
            public const string W0113 = "W0113";
            /// <summary>
            /// [ロケーション]に存在するロケーションを「納入場所」に入力してください。
            /// </summary>
            public const string W0114 = "W0114";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]に存在する棚を「納入棚」に入力してください。
            /// </summary>
            public const string W0115 = "W0115";
            /// <summary>
            /// Gloviaのインストールを行ってください。
            /// </summary>
            public const string W0116 = "W0116";
            /// <summary>
            /// 「主要仕入先」を登録してください。
            /// </summary>
            public const string W0117 = "W0117";
            /// <summary>
            /// 「仕入先」を登録してください。
            /// </summary>
            public const string W0118 = "W0118";
            /// <summary>
            /// 「単価」を入力してください。
            /// </summary>
            public const string W0120 = "W0120";
            /// <summary>
            /// 「適用開始日」を入力してください。
            /// </summary>
            public const string W0121 = "W0121";
            /// <summary>
            /// 「マスタLOC」を入力してください。
            /// </summary>
            public const string W0122 = "W0122";
            /// <summary>
            /// 「仕入先」を入力してください。
            /// </summary>
            public const string W0123 = "W0123";
            /// <summary>
            /// 「調達担当」を入力してください。
            /// </summary>
            public const string W0124 = "W0124";
            /// <summary>
            /// 「安全在庫」を入力してください。
            /// </summary>
            public const string W0126 = "W0126";
            /// <summary>
            /// リストに登録されていない「適用開始日」を入力してください。
            /// </summary>
            public const string W0127 = "W0127";
            /// <summary>
            /// リストに登録されていない「マスタLOC」を入力してください。
            /// </summary>
            public const string W0128 = "W0128";
            /// <summary>
            /// リストに登録されていない「予算単位」を入力してください。
            /// </summary>
            public const string W0129 = "W0129";
            /// <summary>
            /// 他のユーザによってデータを変更された可能性があります。再度操作をやり直してください。
            /// </summary>
            public const string W0130 = "W0130";
            /// <summary>
            /// 登録しようとしたデータは既に登録済みです。
            /// </summary>
            public const string W0131 = "W0131";
            /// <summary>
            /// 適用開始日は、最終納期日より未来日を指定してください。
            /// </summary>
            public const string W0132 = "W0132";
            /// <summary>
            /// 「単位」を入力してください。
            /// </summary>
            public const string W0133 = "W0133";
            /// <summary>
            /// 「原価タイプ」を入力してください。
            /// </summary>
            public const string W0134 = "W0134";
            /// <summary>
            /// [原価タイプ]に存在する「原価タイプ」を入力してください。
            /// </summary>
            public const string W0135 = "W0135";
            /// <summary>
            /// 「有効日」を入力してください。
            /// </summary>
            public const string W0136 = "W0136";
            /// <summary>
            /// 指定された品番は存在しません。品番検索して確認してください。
            /// </summary>
            public const string W0137 = "W0137";
            /// <summary>
            /// ダウンロードに失敗しました。
            /// </summary>
            public const string W0138 = "W0138";
            /// <summary>
            /// 「予算単位グループ」を選択してください。
            /// </summary>
            public const string W0139 = "W0139";
            /// <summary>
            /// 検索条件に該当する印刷データはありません。
            /// </summary>
            public const string W0140 = "W0140";
            /// <summary>
            /// 印刷データはありません。
            /// </summary>
            public const string W0141 = "W0141";
            /// <summary>
            /// 品番と客先品番は、どちらか一方を指定してください。
            /// </summary>
            public const string W0143 = "W0143";
            /// <summary>
            /// 「顧客コード」、「顧客品番」はセットで入力してください。
            /// </summary>
            public const string W0144 = "W0144";
            /// <summary>
            /// 半角の英大文字、数字、または記号を組み合わせた文字列を入力してください。
            /// </summary>
            public const string W0145 = "W0145";
            /// <summary>
            /// 半角の英大文字または数字を組み合わせた文字列を入力してください。
            /// </summary>
            public const string W0146 = "W0146";
            /// <summary>
            /// [ユーザマスタ]に「GLOVIA Operator ID」を設定してください。
            /// </summary>
            public const string W0147 = "W0147";
            /// <summary>
            /// 会社コード以外に、どれか一つ以上の項目を指定してください。
            /// </summary>
            public const string W0148 = "W0148";
            /// <summary>
            /// [製品系列]に存在する「電池区分」を入力してください。
            /// </summary>
            public const string W0149 = "W0149";
            /// <summary>
            /// 品番を選択してください。
            /// </summary>
            public const string W0150 = "W0150";
            /// <summary>
            /// 「品目」を入力した場合は、「マスタLOC」を入力してください。
            /// </summary>
            public const string W0151 = "W0151";
            /// <summary>
            /// 削除済の品番です。削除されていない品番を入力してください。
            /// </summary>
            public const string W0152 = "W0152";
            /// <summary>
            /// 「購買単位」は、在庫単位と同じ単位、もしくは変換可能な単位を入力してください。
            /// </summary>
            public const string W0153 = "W0153";
            /// <summary>
            /// 「単位」は、購買単位と同じ単位、もしくは変換可能な単位を入力してください。
            /// </summary>
            public const string W0154 = "W0154";
            /// <summary>
            /// 受入可能なロケーションを入力してください。
            /// </summary>
            public const string W0155 = "W0155";
            /// <summary>
            /// 発注確定対象データはありません。
            /// </summary>
            public const string W0157 = "W0157";
            /// <summary>
            /// 選択行の適用開始日は、最終納期日以前である為編集できません。
            /// </summary>
            public const string W0158 = "W0158";
            /// <summary>
            /// ダウンロードするデータがありません。
            /// </summary>
            public const string W0160 = "W0160";
            /// <summary>
            /// 品目を指定したときは、マスタLOCを指定してください。
            /// </summary>
            public const string W0161 = "W0161";
            /// <summary>
            /// 削除品目は指定できません。品目を入力しなおしてください。
            /// </summary>
            public const string W0162 = "W0162";
            /// <summary>
            /// 明細部にデータが設定されていません。
            /// </summary>
            public const string W0163 = "W0163";
            /// <summary>
            /// 編集する行を選択してください。
            /// </summary>
            public const string W0165 = "W0165";
            /// <summary>
            /// 削除する行を選択してください。
            /// </summary>
            public const string W0166 = "W0166";
            /// <summary>
            /// 入力されているいない「顧客コード」「顧客品番」を入力してください。
            /// </summary>
            public const string W0167 = "W0167";
            /// <summary>
            /// 仕入先ロケーションが登録されていません。相手先区分のチェックを外してください。
            /// </summary>
            public const string W0168 = "W0168";
            /// <summary>
            /// 「保存場所」に使用できない文字（*,?等）が含まれています。「保存場所」を変更してください。
            /// </summary>
            public const string W0169 = "W0169";
            /// <summary>
            /// 「保存場所」に書き込み権限がありません。「保存場所」を変更し再実行してください。
            /// </summary>
            public const string W0170 = "W0170";
            /// <summary>
            /// ファイルのダウンロードに失敗しました。ファイルが開かれている可能性があります。$CR$対象ファイルを閉じて、再実行してください。
            /// </summary>
            public const string W0171 = "W0171";
            /// <summary>
            /// 「対象日」を入力してください。
            /// </summary>
            public const string W0172 = "W0172";
            /// <summary>
            /// 発注は確定していますが、CPO変換の警告があります。
            /// </summary>
            public const string W0173 = "W0173";
            /// <summary>
            /// 「納入場所」を入力してください。
            /// </summary>
            public const string W0174 = "W0174";
            /// <summary>
            /// CPO変換済みの予算単位は、確定対象にできません。確定対象のチェックを外してください。
            /// </summary>
            public const string W0175 = "W0175";
            /// <summary>
            /// 「プリンタ」を選択してください。
            /// </summary>
            public const string W0176 = "W0176";
            /// <summary>
            /// プリンタへの印刷処理に失敗しました。
            /// </summary>
            public const string W0177 = "W0177";
            /// <summary>
            /// PDFの出力処理に失敗しました。
            /// </summary>
            public const string W0178 = "W0178";
            /// <summary>
            /// [品目マスタ]に仕入先が設定されていません。「品番」を入力し直してください。
            /// </summary>
            public const string W0179 = "W0179";
            /// <summary>
            /// [品目マスタ]に調達担当が設定されていません。調達担当を設定してください。
            /// </summary>
            public const string W0180 = "W0180";
            /// <summary>
            /// 「納入場所」が設定されていません。「納入場所」を設定してください。
            /// </summary>
            public const string W0181 = "W0181";
            /// <summary>
            /// 「納入棚」が設定されていません。「納入棚」を設定してください。
            /// </summary>
            public const string W0182 = "W0182";
            /// <summary>
            /// この納入場所では棚は管理しません。入力した納入棚を破棄します。
            /// </summary>
            public const string W0183 = "W0183";
            /// <summary>
            /// 「納入棚」を入力してください。
            /// </summary>
            public const string W0184 = "W0184";
            /// <summary>
            /// 「計画年月」を入力してください。
            /// </summary>
            public const string W0185 = "W0185";
            /// <summary>
            /// 「計画年月」を正しく入力して下さい。
            /// </summary>
            public const string W0186 = "W0186";
            /// <summary>
            /// [停止理由]に存在する「使用区分」を入力してください。
            /// </summary>
            public const string W0187 = "W0187";
            /// <summary>
            /// [会計グループコード]に存在する「A/C区分」を入力してください。
            /// </summary>
            public const string W0188 = "W0188";
            /// <summary>
            /// [単位マスタ]に存在する「購買単位」を入力してください。
            /// </summary>
            public const string W0189 = "W0189";
            /// <summary>
            /// [汎用マスタ]に存在する「検査区分」を入力してください。
            /// </summary>
            public const string W0190 = "W0190";
            /// <summary>
            /// [汎用マスタ]に存在する「発注区分」を入力してください。
            /// </summary>
            public const string W0191 = "W0191";
            /// <summary>
            /// [汎用マスタ]に存在する「取引別区分」を入力してください。
            /// </summary>
            public const string W0192 = "W0192";
            /// <summary>
            /// [汎用マスタ]に存在する「支給区分」を入力してください。
            /// </summary>
            public const string W0193 = "W0193";
            /// <summary>
            /// [汎用マスタ]に存在する「納入区分」を入力してください。
            /// </summary>
            public const string W0194 = "W0194";
            /// <summary>
            /// [汎用マスタ]に存在する「有無区分」を入力してください。
            /// </summary>
            public const string W0195 = "W0195";
            /// <summary>
            /// [汎用マスタ]に存在する「伝票発行区分」を入力してください。
            /// </summary>
            public const string W0196 = "W0196";
            /// <summary>
            /// [汎用マスタ]に存在する「梱包区分」を入力してください。
            /// </summary>
            public const string W0197 = "W0197";
            /// <summary>
            /// [部門マスタ]に存在する「設計担当部門」を入力してください。
            /// </summary>
            public const string W0198 = "W0198";
            /// <summary>
            /// [製品コード]に存在する「品名キーワード」を入力してください。
            /// </summary>
            public const string W0199 = "W0199";
            /// <summary>
            /// [在庫ライン]に存在する「品番区分」を入力してください。
            /// </summary>
            public const string W0200 = "W0200";
            /// <summary>
            /// [受入公差]に存在する「調達公差区分」を入力してください。
            /// </summary>
            public const string W0201 = "W0201";
            /// <summary>
            /// [ロケーション]に存在する「ロケーション」を入力してください。
            /// </summary>
            public const string W0202 = "W0202";
            /// <summary>
            /// [棚マスタ]に存在する「棚」を入力してください。
            /// </summary>
            public const string W0203 = "W0203";
            /// <summary>
            /// 選択した「保管ロケーション」は棚管理する為、「保管棚」を入力してください。
            /// </summary>
            public const string W0204 = "W0204";
            /// <summary>
            /// 「発注ロット」には1以上の数値を入力してください。
            /// </summary>
            public const string W0205 = "W0205";
            /// <summary>
            /// 「理由」を入力してください。
            /// </summary>
            public const string W0206 = "W0206";
            /// <summary>
            /// [理由マスタ]に存在する「理由」を設定してください。
            /// </summary>
            public const string W0207 = "W0207";
            /// <summary>
            /// 「処理日」を入力してください。
            /// </summary>
            public const string W0208 = "W0208";
            /// <summary>
            /// 「処理日」には当日以前の日付を指定してください。
            /// </summary>
            public const string W0209 = "W0209";
            /// <summary>
            /// 「ロケーション」を入力してください。
            /// </summary>
            public const string W0210 = "W0210";
            /// <summary>
            /// 「伝票番号」を入力してください。
            /// </summary>
            public const string W0211 = "W0211";
            /// <summary>
            /// 「処理日」は有効期間内の日付を指定してください。
            /// </summary>
            public const string W0212 = "W0212";
            /// <summary>
            /// 支給品の「品番」を指定してください。
            /// </summary>
            public const string W0213 = "W0213";
            /// <summary>
            /// 「棚」を入力してください。
            /// </summary>
            public const string W0214 = "W0214";
            /// <summary>
            /// 「着工日」を入力してください。
            /// </summary>
            public const string W0215 = "W0215";
            /// <summary>
            /// 「着工日」に存在する日付を入力してください。
            /// </summary>
            public const string W0216 = "W0216";
            /// <summary>
            /// 「着工日」には当日以降の日付を入力してください。
            /// </summary>
            public const string W0217 = "W0217";
            /// <summary>
            /// 「オーダ数」を入力してください。
            /// </summary>
            public const string W0218 = "W0218";
            /// <summary>
            /// 「オーダ数」には1以上の数値を入力してください。
            /// </summary>
            public const string W0219 = "W0219";
            /// <summary>
            /// ｢受入日｣の期間指定を正しく入力してください
            /// </summary>
            public const string W0220 = "W0220";
            /// <summary>
            /// ｢受入日｣を入力してください。
            /// </summary>
            public const string W0221 = "W0221";
            /// <summary>
            /// 「注文No」を選択してください。
            /// </summary>
            public const string W0222 = "W0222";
            /// <summary>
            /// 「調整日」を入力してください。
            /// </summary>
            public const string W0223 = "W0223";
            /// <summary>
            /// 「調整日」に存在する日付を入力してください。
            /// </summary>
            public const string W0224 = "W0224";
            /// <summary>
            /// 「調整日」は当日～月末までの日付を入力してください。
            /// </summary>
            public const string W0225 = "W0225";
            /// <summary>
            /// 「出庫明細No」「出庫元ロケーション」「予算単位」「出庫日」の１つ以上は入力してください。
            /// </summary>
            public const string W0226 = "W0226";
            /// <summary>
            /// [ロケーション]に存在する「出庫元ロケーション」を入力してください。
            /// </summary>
            public const string W0227 = "W0227";
            /// <summary>
            /// 「出庫日」の期間の大小関係を正しく入力してください。
            /// </summary>
            public const string W0228 = "W0228";
            /// <summary>
            /// [予算単位]に存在する「出庫元予算単位」を入力してください。
            /// </summary>
            public const string W0229 = "W0229";
            /// <summary>
            /// 印刷を行う出庫明細書の「選択」にチェックを入れてください。
            /// </summary>
            public const string W0230 = "W0230";
            /// <summary>
            /// 印刷するデータの「印刷対象」にチェックを入れてください。
            /// </summary>
            public const string W0231 = "W0231";
            /// <summary>
            /// 「納入予定日」を入力してください。
            /// </summary>
            public const string W0232 = "W0232";
            /// <summary>
            /// 「納入予定日」には当日以降の日付を入力してください。
            /// </summary>
            public const string W0233 = "W0233";
            /// <summary>
            /// 「受入ロケーション」を入力してください。
            /// </summary>
            public const string W0234 = "W0234";
            /// <summary>
            /// 購買オーダが見つかりません
            /// </summary>
            public const string W0235 = "W0235";
            /// <summary>
            /// 直材の「品番」を指定してください。
            /// </summary>
            public const string W0236 = "W0236";
            /// <summary>
            /// 間材の「品番」を指定してください。
            /// </summary>
            public const string W0237 = "W0237";
            /// <summary>
            /// 指定した「品番」は顧客支給品ではないため、単価を指定してください。
            /// </summary>
            public const string W0238 = "W0238";
            /// <summary>
            /// 翌月以降の生産計画がありません。
            /// </summary>
            public const string W0239 = "W0239";
            /// <summary>
            /// 翌々月以降の生産計画がありません。
            /// </summary>
            public const string W0240 = "W0240";
            /// <summary>
            /// 選択したデータは既に完了しているため変更できません。未完了のデータを選択してください。
            /// </summary>
            public const string W0241 = "W0241";
            /// <summary>
            /// 入力した「納期」に適用される単価は現在の単価と異なるため、変更できません。「納期」を入力し直してください。
            /// </summary>
            public const string W0242 = "W0242";
            /// <summary>
            /// 「数量」を増やすことはできません。「数量」を減らしてください。
            /// </summary>
            public const string W0243 = "W0243";
            /// <summary>
            /// 「基点月度」を入力してください。
            /// </summary>
            public const string W0244 = "W0244";
            /// <summary>
            /// 「基点月度」には当月以降の月度を入力してください。
            /// </summary>
            public const string W0245 = "W0245";
            /// <summary>
            /// 変更対象の「CPO」を選択してください。
            /// </summary>
            public const string W0247 = "W0247";
            /// <summary>
            /// 選択した「CPO」は発注確定済みの為変更できません。未確定の「CPO」を選択してください。
            /// </summary>
            public const string W0248 = "W0248";
            /// <summary>
            /// 参照する「PO」または「発注確定済CPO」を選択してください。
            /// </summary>
            public const string W0249 = "W0249";
            /// <summary>
            /// 数量1以上の「PO」を選択してください。
            /// </summary>
            public const string W0250 = "W0250";
            /// <summary>
            /// 「変更後CPO」を入力してください。
            /// </summary>
            public const string W0251 = "W0251";
            /// <summary>
            /// 「変更後CPO」は「変更前CPO」よりも少ない数量を入力してください。
            /// </summary>
            public const string W0252 = "W0252";
            /// <summary>
            /// 指定された「かんばんNo」の情報が登録されています。変更で登録を行ってください。
            /// </summary>
            public const string W0253 = "W0253";
            /// <summary>
            /// 指定された「かんばんNo」の情報が登録されていません。新規で登録を行ってください。
            /// </summary>
            public const string W0254 = "W0254";
            /// <summary>
            /// 「かんばんNo」を入力してください。
            /// </summary>
            public const string W0255 = "W0255";
            /// <summary>
            /// 「かんばん種別」を入力してください。
            /// </summary>
            public const string W0256 = "W0256";
            /// <summary>
            /// リストに存在する「かんばん種別」を入力してください。
            /// </summary>
            public const string W0257 = "W0257";
            /// <summary>
            /// 「品番・版数」に単品は入力できません。上位品番を入力してください。
            /// </summary>
            public const string W0258 = "W0258";
            /// <summary>
            /// 「品番・版数」に完成品以外は入力できません。完成品を入力してください。
            /// </summary>
            public const string W0259 = "W0259";
            /// <summary>
            /// 「品番・版数」に完成品は入力できません。完成品以外を入力してください。
            /// </summary>
            public const string W0260 = "W0260";
            /// <summary>
            /// 指定品番に対応する上位品番が存在しません。
            /// </summary>
            public const string W0261 = "W0261";
            /// <summary>
            /// 「上位品番・版数」には、「品番」の構成する上位品番を入力してください。
            /// </summary>
            public const string W0262 = "W0262";
            /// <summary>
            /// スケジュールの値が取得できませんでした。管理者に連絡してください。
            /// </summary>
            public const string W0263 = "W0263";
            /// <summary>
            /// 「出庫年月」を入力してください。
            /// </summary>
            public const string W0264 = "W0264";
            /// <summary>
            /// 「出庫日」を入力してください。
            /// </summary>
            public const string W0265 = "W0265";
            /// <summary>
            /// [予算単位]に存在する「出庫先予算単位」を入力してください。
            /// </summary>
            public const string W0266 = "W0266";
            /// <summary>
            /// 「納期」には翌々月の末日までを入力してください。
            /// </summary>
            public const string W0267 = "W0267";
            /// <summary>
            /// 未処理のHHT受入データが存在します。HHTデータ取込前に受け入れ処理を行ってください。
            /// </summary>
            public const string W0270 = "W0270";
            /// <summary>
            /// 「出庫元ロケーション」を入力してください。
            /// </summary>
            public const string W0271 = "W0271";
            /// <summary>
            /// 会社コードが[会社コードマスタ]に見つかりません。
            /// </summary>
            public const string W0272 = "W0272";
            /// <summary>
            /// 予算単位が[予算単位マスタ]に見つかりません。
            /// </summary>
            public const string W0273 = "W0273";
            /// <summary>
            /// ロケーションが[ロケーションマスタ]に見つかりません。
            /// </summary>
            public const string W0274 = "W0274";
            /// <summary>
            /// 棚が[棚マスタ]に見つかりません。
            /// </summary>
            public const string W0275 = "W0275";
            /// <summary>
            /// 「品番」「版数」が[品目マスタ]に見つかりません。
            /// </summary>
            public const string W0276 = "W0276";
            /// <summary>
            /// 指定した「品番」「ロットNo」に該当する受入数が見つかりません。有効な「品番」「ロットNo」を入力してください。
            /// </summary>
            public const string W0277 = "W0277";
            /// <summary>
            /// 未処理のHHT出庫データが存在します。HHTデータ取込前に出庫処理を行ってください。
            /// </summary>
            public const string W0278 = "W0278";
            /// <summary>
            /// 「仕入先」「調達担当」「予算単位」「品番」のいずれか１つを必ず入力してください。
            /// </summary>
            public const string W0279 = "W0279";
            /// <summary>
            /// 「仕入先」を選択してください。
            /// </summary>
            public const string W0280 = "W0280";
            /// <summary>
            /// 「仕入先コード」「仕入先名」「索引カナ」のいずれか１つを必ず入力してください。
            /// </summary>
            public const string W0281 = "W0281";
            /// <summary>
            /// 「出庫元棚」を入力してください。
            /// </summary>
            public const string W0282 = "W0282";
            /// <summary>
            /// [棚マスタ]に存在する「出庫元棚」を入力してください。
            /// </summary>
            public const string W0283 = "W0283";
            /// <summary>
            /// 「出庫先棚」を入力してください。
            /// </summary>
            public const string W0284 = "W0284";
            /// <summary>
            /// [棚マスタ]に存在する「出庫先棚」を入力してください。
            /// </summary>
            public const string W0285 = "W0285";
            /// <summary>
            /// 「出庫先ロケーション」を入力してください。
            /// </summary>
            public const string W0286 = "W0286";
            /// <summary>
            /// [ロケーション]に存在する「出庫先ロケーション」を入力してください。
            /// </summary>
            public const string W0287 = "W0287";
            /// <summary>
            /// 「出庫先予算単位」を入力してください。
            /// </summary>
            public const string W0288 = "W0288";
            /// <summary>
            /// 実数管理品現品票の印刷対象データを選択してください。
            /// </summary>
            public const string W0289 = "W0289";
            /// <summary>
            /// 仕入先支給有償無償区分が無償支給の品番を指定してください。
            /// </summary>
            public const string W0290 = "W0290";
            /// <summary>
            /// 購買単位が未設定の品番は指定できません。品番に購買単位を設定してください。
            /// </summary>
            public const string W0291 = "W0291";
            /// <summary>
            /// 在庫単位が未設定の品番は指定できません。品番に在庫単位を設定してください。
            /// </summary>
            public const string W0292 = "W0292";
            /// <summary>
            /// [一般単位変換マスタ]が設定されていません。単位変換係数を設定してください。
            /// </summary>
            public const string W0293 = "W0293";
            /// <summary>
            /// [ロケーションマスタ]に「ロケーション」を設定してください。
            /// </summary>
            public const string W0294 = "W0294";
            /// <summary>
            /// [棚マスタ]に「棚」を設定してください。
            /// </summary>
            public const string W0295 = "W0295";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]に「予算単位」を設定してください。
            /// </summary>
            public const string W0296 = "W0296";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]に存在する「予算単位」を入力してください。
            /// </summary>
            public const string W0297 = "W0297";
            /// <summary>
            /// 「在庫単位に対する数量」が現在在庫数を超えています。数量を確認してください。
            /// </summary>
            public const string W0298 = "W0298";
            /// <summary>
            /// 「金額」が最大値を超えています。「数量」と「単価」を確認してください。
            /// </summary>
            public const string W0299 = "W0299";
            /// <summary>
            /// [出力先]を指定してください。
            /// </summary>
            public const string W0300 = "W0300";
            /// <summary>
            /// 「発行日」の期間の大小関係を正しく入力してください。
            /// </summary>
            public const string W0301 = "W0301";
            /// <summary>
            /// 「注文書発行No」を選択してください。
            /// </summary>
            public const string W0302 = "W0302";
            /// <summary>
            /// 「在庫単位に対する数量」が最大値を超えています。数量を確認してください。
            /// </summary>
            public const string W0303 = "W0303";
            /// <summary>
            /// 「購買単位に対する数量」が最大値を超えています。数量を確認してください。
            /// </summary>
            public const string W0304 = "W0304";
            /// <summary>
            /// 「支給年月」を入力してください。
            /// </summary>
            public const string W0305 = "W0305";
            /// <summary>
            /// 検索条件に該当するデータはありません。条件を変更してください。
            /// </summary>
            public const string W0306 = "W0306";
            /// <summary>
            /// 納品書Noに該当するデータはありません。有効な納品書Noを入力してください
            /// </summary>
            public const string W0307 = "W0307";
            /// <summary>
            /// 既に箱数分の受入処理済みです。納品書Noを確認してください。
            /// </summary>
            public const string W0308 = "W0308";
            /// <summary>
            /// 受入数が受入予定数を超えています。受入数を確認してください。
            /// </summary>
            public const string W0309 = "W0309";
            /// <summary>
            /// 「受入数」を正しく入力してください。
            /// </summary>
            public const string W0310 = "W0310";
            /// <summary>
            /// 「注文書発行No」を入力してください。
            /// </summary>
            public const string W0312 = "W0312";
            /// <summary>
            /// 「注文書発行No枝番」を入力してください。
            /// </summary>
            public const string W0313 = "W0313";
            /// <summary>
            /// 「注文書発行No頁」を入力してください。
            /// </summary>
            public const string W0314 = "W0314";
            /// <summary>
            /// 別の送付先グループに登録されてない「品番」を入力して下さい。
            /// </summary>
            public const string W0315 = "W0315";
            /// <summary>
            /// 「品番」には外作品
            /// </summary>
            public const string W0316 = "W0316";
            /// <summary>
            /// 「送付先グループ」が空白のデータを登録後、登録して下さい。
            /// </summary>
            public const string W0317 = "W0317";
            /// <summary>
            /// 指定した「予算単位」は使用できません。在庫管理する「予算単位」を指定してください。
            /// </summary>
            public const string W0318 = "W0318";
            /// <summary>
            /// 「数量」が現在在庫数を超えています。数量を確認してください。
            /// </summary>
            public const string W0321 = "W0321";
            /// <summary>
            /// 「送付先グループ」が設定されているデータを削除してから、「送付先グループ」が空白のデータを削除して下さい。
            /// </summary>
            public const string W0322 = "W0322";
            /// <summary>
            /// データは変更されていません。データを変更後、登録してください。
            /// </summary>
            public const string W0323 = "W0323";
            /// <summary>
            /// 数量1以上の「CPO」を選択してください。
            /// </summary>
            public const string W0324 = "W0324";
            /// <summary>
            /// 単価未決のデータは存在しません。
            /// </summary>
            public const string W0325 = "W0325";
            /// <summary>
            /// 対象の予算単位は、MRP実行実績がありません。MRPを実行してください。
            /// </summary>
            public const string W0326 = "W0326";
            /// <summary>
            /// 指定された納品書Noは既に一覧に追加されています。
            /// </summary>
            public const string W0327 = "W0327";
            /// <summary>
            /// 「受入日」を正しく入力してください。
            /// </summary>
            public const string W0328 = "W0328";
            /// <summary>
            /// 出庫元ロケーション、出庫元棚が未設定の品番は指定できません。品番に出庫元ロケーション、出庫元棚を設定してください。
            /// </summary>
            public const string W0329 = "W0329";
            /// <summary>
            /// 送付先マスタに設定されていない以下の品番は印刷できませんでした。送付先マスタの設定をしてください。{0}
            /// </summary>
            public const string W0330 = "W0330";
            /// <summary>
            /// 「受入数」を入力してください。受入処理を行わない場合は"0"を入力してください。
            /// </summary>
            public const string W0331 = "W0331";
            /// <summary>
            /// ロットNoを入力してください。
            /// </summary>
            public const string W0332 = "W0332";
            /// <summary>
            /// 受入処理を行うデータを選択してください。
            /// </summary>
            public const string W0333 = "W0333";
            /// <summary>
            /// 「受入ロケーション」には、ロケーション区分が受入ヤードのロケーションを指定してください。
            /// </summary>
            public const string W0334 = "W0334";
            /// <summary>
            /// 「受入棚」を入力してください。
            /// </summary>
            public const string W0335 = "W0335";
            /// <summary>
            /// ハンディが正しく接続されているか確認してください。
            /// </summary>
            public const string W0336 = "W0336";
            /// <summary>
            /// 適用開始日は、最早納期日以前を指定してください。
            /// </summary>
            public const string W0337 = "W0337";
            /// <summary>
            /// 「納品書No」を選択してください。
            /// </summary>
            public const string W0338 = "W0338";
            /// <summary>
            /// 「値差」を入力してください。
            /// </summary>
            public const string W0339 = "W0339";
            /// <summary>
            /// [汎用マスタ］に存在する「プロジェクトコード」を入力してください。
            /// </summary>
            public const string W0340 = "W0340";
            /// <summary>
            /// 実数管理品のため「収容数」には1以上の数値を入力してください。
            /// </summary>
            public const string W0341 = "W0341";
            /// <summary>
            /// 無効なフェリカIDが指定されました。$CR$ユーザーに対するフェリカIDの割り当てを行って下さい。
            /// </summary>
            public const string W0342 = "W0342";
            /// <summary>
            /// 参照する行を選択してください。
            /// </summary>
            public const string W0343 = "W0343";
            /// <summary>
            /// 「車種コード」又は「品番」を指定してください。
            /// </summary>
            public const string W0344 = "W0344";
            /// <summary>
            /// [電池品種]に存在する「電池品種区分」を入力してください。
            /// </summary>
            public const string W0345 = "W0345";
            /// <summary>
            /// [Ｍ換算値]に文字が含まれています。未設定にするか数値を設定して下さい。
            /// </summary>
            public const string W0346 = "W0346";
            /// <summary>
            /// 着工日と同じ年月のかんばんは登録済です。変更を行ってください。
            /// </summary>
            public const string W0347 = "W0347";
            /// <summary>
            /// 数量を０で入力し、削除を行う場合は、着工日の変更は行わないでください。
            /// </summary>
            public const string W0348 = "W0348";
            /// <summary>
            /// 着工日の変更は、同月内しかできません。月が変わる場合、削除して登録し直してください。
            /// </summary>
            public const string W0349 = "W0349";
            /// <summary>
            /// 出庫元ロケーションが異なる品番は設定できません。出庫元ロケーションが同じ品番を設定してください。
            /// </summary>
            public const string W0350 = "W0350";
            /// <summary>
            /// [顧客マスタ]に存在する「顧客コード」を入力してください。
            /// </summary>
            public const string W0351 = "W0351";
            /// <summary>
            /// フェリカカードのユーザーはPeveMaCSを使用する権限がありません。$CR$権限が必要な場合は管理者に連絡して下さい。
            /// </summary>
            public const string W0352 = "W0352";
            /// <summary>
            /// 指定した予算単位はマスタロケーションと対応していません。予算単位を指定し直してください。
            /// </summary>
            public const string W0353 = "W0353";
            /// <summary>
            /// 印刷を行う品番ＱＲの「選択」にチェックを入れてください。
            /// </summary>
            public const string W0354 = "W0354";
            /// <summary>
            /// 印刷を行う予算単位ＱＲの「選択」にチェックを入れてください。
            /// </summary>
            public const string W0355 = "W0355";
            /// <summary>
            /// 「品番」に内製品以外が指定されています。「品番」に内製品を指定してください。
            /// </summary>
            public const string W0356 = "W0356";
            /// <summary>
            /// 「選択使用」にチェックを入れた場合は、「ダミー品番」にもチェックを入れてください。
            /// </summary>
            public const string W0357 = "W0357";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]をメンテナンス後、マスタLOCを変更してください。
            /// </summary>
            public const string W0358 = "W0358";
            /// <summary>
            /// 「基準日」は有効期間内の日付を指定してください。
            /// </summary>
            public const string W0359 = "W0359";
            /// <summary>
            /// 翌期標準単価が未設定の品番が存在します。$CR$翌期単価の準備後、再度処理を行ってください。
            /// </summary>
            public const string W0360 = "W0360";
            /// <summary>
            /// [会計グループコード]に存在する会計グループコードを入力してください。
            /// </summary>
            public const string W0361 = "W0361";
            /// <summary>
            /// 単位変換後の「発注ロット」が1以下のため変更できません。「購買単位」を入力し直してください。
            /// </summary>
            public const string W0362 = "W0362";
            /// <summary>
            /// 単位変換後の「発注ロット」が1以下のため変更できません。「単位」を入力し直してください。
            /// </summary>
            public const string W0363 = "W0363";
            /// <summary>
            /// 指定された品番は進行エンジニアリング品のため、標準単価を設定できません。
            /// </summary>
            public const string W0364 = "W0364";
            /// <summary>
            /// [原価品目]に標準単価を登録できませんでした。
            /// </summary>
            public const string W0365 = "W0365";
            /// <summary>
            /// [原価品目詳細]に標準単価を登録できませんでした。
            /// </summary>
            public const string W0366 = "W0366";
            /// <summary>
            /// [原価品目]の標準単価を削除できませんでした。
            /// </summary>
            public const string W0367 = "W0367";
            /// <summary>
            /// [原価品目詳細]の標準単価を削除できませんでした。
            /// </summary>
            public const string W0368 = "W0368";
            /// <summary>
            /// 該当件数が表示最大件数を超えているため、全件を表示できません。$CR$条件を絞って再検索してください。
            /// </summary>
            public const string W0369 = "W0369";
            /// <summary>
            /// 品番が[品目原価]に見つかりません。標準原価を登録してください。
            /// </summary>
            public const string W0370 = "W0370";
            /// <summary>
            /// 「適用日」を入力してください。
            /// </summary>
            public const string W0371 = "W0371";
            /// <summary>
            /// 「数量」を入力してください。
            /// </summary>
            public const string W0372 = "W0372";
            /// <summary>
            /// 「旧単価」を入力してください。
            /// </summary>
            public const string W0373 = "W0373";
            /// <summary>
            /// 「新単価」を入力してください。
            /// </summary>
            public const string W0374 = "W0374";
            /// <summary>
            /// 「翌期単価準備処理」でチェックを再度実施してください。
            /// </summary>
            public const string W0375 = "W0375";
            /// <summary>
            /// 「有効日」を正しく入力してください。
            /// </summary>
            public const string W0376 = "W0376";
            /// <summary>
            /// 「値差品番」を入力してください。
            /// </summary>
            public const string W0377 = "W0377";
            /// <summary>
            /// [品目マスタ][汎用マスタ]に存在する「値差品番」を入力してください。
            /// </summary>
            public const string W0378 = "W0378";
            /// <summary>
            /// 「対象年月」を入力してください。
            /// </summary>
            public const string W0379 = "W0379";
            /// <summary>
            /// ｢対象年月｣を正しく入力してください
            /// </summary>
            public const string W0380 = "W0380";
            /// <summary>
            /// [出力帳票]を選択してください。
            /// </summary>
            public const string W0381 = "W0381";
            /// <summary>
            /// 既に棚卸原票発行済です。棚卸原票を再発行する場合は、棚卸原票取消し後に実行してください。
            /// </summary>
            public const string W0382 = "W0382";
            /// <summary>
            /// 棚卸原票発行済または棚卸原票入力中ではありません。
            /// </summary>
            public const string W0383 = "W0383";
            /// <summary>
            /// 棚卸数が入力されていません。
            /// </summary>
            public const string W0384 = "W0384";
            /// <summary>
            /// 未処理の白票が残っています。
            /// </summary>
            public const string W0385 = "W0385";
            /// <summary>
            /// 循環棚卸公差を超えています。
            /// </summary>
            public const string W0386 = "W0386";
            /// <summary>
            /// 現在庫数に棚卸差異数を加算すると、引当数未満になります。
            /// </summary>
            public const string W0388 = "W0388";
            /// <summary>
            /// 現在庫数に棚卸差異数を加算すると、予約数未満になります。
            /// </summary>
            public const string W0389 = "W0389";
            /// <summary>
            /// 現在庫数に棚卸差異数を加算すると、引当数と予約数の合計未満になります。
            /// </summary>
            public const string W0390 = "W0390";
            /// <summary>
            /// 現在庫数に棚卸差異数を加算すると、負値になります。
            /// </summary>
            public const string W0391 = "W0391";
            /// <summary>
            /// ロット番号が誤っています。
            /// </summary>
            public const string W0392 = "W0392";
            /// <summary>
            /// シリアル番号が重複しています。
            /// </summary>
            public const string W0393 = "W0393";
            /// <summary>
            /// 棚卸状態が棚卸棚卸原票確認済ではありません。棚卸差異レポート発行を実施してください。
            /// </summary>
            public const string W0394 = "W0394";
            /// <summary>
            /// 「棚卸年月」を入力して下さい。
            /// </summary>
            public const string W0395 = "W0395";
            /// <summary>
            /// [品目AGC］に存在する「品目AGC」を入力して下さい。
            /// </summary>
            public const string W0396 = "W0396";
            /// <summary>
            /// 顧客支給品の「品番」は指定できません。「品番」を指定し直してください。
            /// </summary>
            public const string W0397 = "W0397";
            /// <summary>
            /// 「棚卸実施単位」を入力してください。
            /// </summary>
            public const string W0398 = "W0398";
            /// <summary>
            /// [棚卸実施単位マスタ]に存在する「棚卸実施単位」を入力してください。
            /// </summary>
            public const string W0399 = "W0399";
            /// <summary>
            /// 変更する「棚卸実施単位」を選択してください。
            /// </summary>
            public const string W0400 = "W0400";
            /// <summary>
            /// 削除する「棚卸実施単位」を選択してください。
            /// </summary>
            public const string W0401 = "W0401";
            /// <summary>
            /// 「棚卸実施単位名」を入力してください。
            /// </summary>
            public const string W0402 = "W0402";
            /// <summary>
            /// 「単価適用基準日」を入力して下さい。
            /// </summary>
            public const string W0403 = "W0403";
            /// <summary>
            /// 「ロケーション棚卸実施単位紐付保守画面」にて棚卸実施単位に割当てられているロケーションを外してから棚卸実施単位を削除してください。
            /// </summary>
            public const string W0404 = "W0404";
            /// <summary>
            /// HHT出庫データにエラーが存在します。エラー内容を確認してください。
            /// </summary>
            public const string W0405 = "W0405";
            /// <summary>
            /// 棚卸状態が棚卸原票更新済ではありません。$CR$新規に原票を発行する場合は、棚卸原票取消を実施してください。
            /// </summary>
            public const string W0406 = "W0406";
            /// <summary>
            /// 「棚卸原票発行日」を入力してください。
            /// </summary>
            public const string W0407 = "W0407";
            /// <summary>
            /// 「棚卸原票発行日」には当日以前の日付を指定してください。
            /// </summary>
            public const string W0408 = "W0408";
            /// <summary>
            /// 「棚卸原票発行日」は有効期間内の日付を指定してください。
            /// </summary>
            public const string W0409 = "W0409";
            /// <summary>
            /// 棚卸状態が棚卸原票更新済です。棚卸入力はできません。
            /// </summary>
            public const string W0410 = "W0410";
            /// <summary>
            /// 「棚卸実施単位」は、8桁で入力してください。
            /// </summary>
            public const string W0411 = "W0411";
            /// <summary>
            /// 「棚卸実施単位」が見割り当てのロケーションが存在します。棚卸実施単位を入力するか棚卸対象外にチェックをつけてください。
            /// </summary>
            public const string W0412 = "W0412";
            /// <summary>
            /// 標準単価に０円より大きい値を入力してください。
            /// </summary>
            public const string W0413 = "W0413";
            /// <summary>
            /// 棚卸を発行しましたが、原票を印刷するデータがありません。$CR$ロケーション棚卸実施単位紐付保守画面で、棚卸実施単位の状態を確認してください。
            /// </summary>
            public const string W0414 = "W0414";
            /// <summary>
            /// 棚卸状態が更新済の原票に白票を追加できません。棚卸実施単位を確認してください。
            /// </summary>
            public const string W0415 = "W0415";
            /// <summary>
            /// 「追加数」を入力して下さい。
            /// </summary>
            public const string W0416 = "W0416";
            /// <summary>
            /// 棚卸原票番号が最大値に達しているため、白票を追加することができません。
            /// </summary>
            public const string W0417 = "W0417";
            /// <summary>
            /// 「追加数」に指定された数分を追加すると最大値を超えてしまいます。$CR$「追加数」を変更してください。
            /// </summary>
            public const string W0418 = "W0418";
            /// <summary>
            /// 他の端末でＭＲＰ起動処理中です。時間をおいてから再度実行して下さい。
            /// </summary>
            public const string W0419 = "W0419";
            /// <summary>
            /// 「在庫更新日」を入力してください。
            /// </summary>
            public const string W0420 = "W0420";
            /// <summary>
            /// 「在庫更新日」が棚卸原票発効日よりも過去日になっています。$CR$在庫更新日付を確認してください。
            /// </summary>
            public const string W0421 = "W0421";
            /// <summary>
            /// 「在庫更新日」は有効期間内の日付を指定してください。
            /// </summary>
            public const string W0422 = "W0422";
            /// <summary>
            /// 「適用開始日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0423 = "W0423";
            /// <summary>
            /// 棚卸状態が棚卸原票更新済の状態です。棚卸実施単位を確認してください。
            /// </summary>
            public const string W0424 = "W0424";
            /// <summary>
            /// 「手配開始日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0425 = "W0425";
            /// <summary>
            /// 棚卸状態が棚卸原票更新済以外の状態です。棚卸実施単位を確認してください。
            /// </summary>
            public const string W0426 = "W0426";
            /// <summary>
            /// 指定された「品番」の情報が登録されています。変更で登録を行ってください。
            /// </summary>
            public const string W0427 = "W0427";
            /// <summary>
            /// 指定された「品番」の情報が登録されていません。
            /// </summary>
            public const string W0428 = "W0428";
            /// <summary>
            /// 「着工日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0429 = "W0429";
            /// <summary>
            /// 「今回確定期間」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0430 = "W0430";
            /// <summary>
            /// 「納期」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0431 = "W0431";
            /// <summary>
            /// 「有効期間」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0432 = "W0432";
            /// <summary>
            /// 「検索適用日」を入力してください。
            /// </summary>
            public const string W0433 = "W0433";
            /// <summary>
            /// 「取込ファイル」が他アプリケーションで使用されています。他アプリケーション使用終了後再実行して下さい。
            /// </summary>
            public const string W0434 = "W0434";
            /// <summary>
            /// すでに対象データが更新されています。登録処理を中止します。
            /// </summary>
            public const string W0435 = "W0435";
            /// <summary>
            /// 未処理の棚卸データが存在します。HHTデータ取込前に受け入れ処理を行ってください。
            /// </summary>
            public const string W0436 = "W0436";
            /// <summary>
            /// 「金額」が最大値を超えています。「数量」を確認してください。
            /// </summary>
            public const string W0437 = "W0437";
            /// <summary>
            /// 「受入日」は有効期間内の日付を指定してください。
            /// </summary>
            public const string W0438 = "W0438";
            /// <summary>
            /// 最新の納品書にて受入処理を行ってください。
            /// </summary>
            public const string W0439 = "W0439";
            /// <summary>
            /// [マスタLOC別品目マスタ]に、該当する品番を設定してください。
            /// </summary>
            public const string W0440 = "W0440";
            /// <summary>
            /// [ML別品目マスタ]の該当する品番に、「棚」を設定してください。
            /// </summary>
            public const string W0441 = "W0441";
            /// <summary>
            /// 棚管理しないロケーションに棚が設定されています。[ロケーションマスタ]を確認してください。
            /// </summary>
            public const string W0442 = "W0442";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]に棚を設定してください。
            /// </summary>
            public const string W0443 = "W0443";
            /// <summary>
            /// [予算単位ロケーション紐付マスタ]に存在する「棚」を入力してください。
            /// </summary>
            public const string W0444 = "W0444";
            /// <summary>
            /// カレンダなしのサイクルは、ＭＲＰを起動できません。$CR$４ヶ月先のカレンダを設定してください。
            /// </summary>
            public const string W0445 = "W0445";
            /// <summary>
            /// 編集対象が標準の場合は削除処理できません。変更処理で標準単価の変更をして下さい。
            /// </summary>
            public const string W0446 = "W0446";
            /// <summary>
            /// 原価繰越を起動できる状態ではありません。翌期単価を準備後、再実行して下さい。
            /// </summary>
            public const string W0447 = "W0447";
            /// <summary>
            /// この会社の原価繰越は起動中です。
            /// </summary>
            public const string W0448 = "W0448";
            /// <summary>
            /// 「受入数量」が受入公差の範囲を超えています。受入公差範囲内で受入を行ってください。
            /// </summary>
            public const string W0449 = "W0449";
            /// <summary>
            /// HHT受信データにエラーがあります。$CR$「エラー内容」修正後、登録処理を行ってください。
            /// </summary>
            public const string W0450 = "W0450";
            /// <summary>
            /// [受入公差]に上限値・下限値を設定してください。
            /// </summary>
            public const string W0451 = "W0451";
            /// <summary>
            /// 同一の棚卸が明細に存在します。入力項目を確認して下さい。
            /// </summary>
            public const string W0452 = "W0452";
            /// <summary>
            /// 削除ボタンをクリックし、HHTより受信した棚卸データファイルを削除して下さい。
            /// </summary>
            public const string W0453 = "W0453";
            /// <summary>
            /// ｢購買内製区分｣を変更できません。部品表を確認してください。
            /// </summary>
            public const string W0454 = "W0454";
            /// <summary>
            /// 展開停止フラグが設定されました。本品番に生産計画を設定してください。
            /// </summary>
            public const string W0455 = "W0455";
            /// <summary>
            /// 展開停止フラグが設定されています。本品番は定期発注対象外となります。
            /// </summary>
            public const string W0456 = "W0456";
            /// <summary>
            /// 実数管理品のため「数量」は、発注ロットの倍数で入力してください。
            /// </summary>
            public const string W0457 = "W0457";
            /// <summary>
            /// 実数管理品のため「変更後CPO」は、発注ロットの倍数で入力してください。
            /// </summary>
            public const string W0458 = "W0458";
            /// <summary>
            /// 帳票のメール情報がマスタに登録されていません。
            /// </summary>
            public const string W0459 = "W0459";
            /// <summary>
            /// 「棚卸実施単位」にロケーションが設定されていません。ロケーション棚卸実施単位保守で設定してください。
            /// </summary>
            public const string W0460 = "W0460";
            /// <summary>
            /// 「予算単位」に対する「マスタLOC」が存在しません。「予算単位」を確認してください。
            /// </summary>
            public const string W0461 = "W0461";
            /// <summary>
            /// 「予算単位」に対して「マスタLOC」が複数存在します。「マスタLOC」を入力してください。
            /// </summary>
            public const string W0462 = "W0462";
            /// <summary>
            /// [予算単位]または[マスタLOC]が不適切な明細が存在します。$CR$無効にするか、棚卸追加入力で設定してください。
            /// </summary>
            public const string W0463 = "W0463";
            /// <summary>
            /// 下位品番に内製品の品番が存在する為、｢購買内製区分｣を変更出来ません。 $CR$下位品番の｢購買内製区分｣を見直してください。
            /// </summary>
            public const string W0464 = "W0464";
            /// <summary>
            /// 上位品番に購買品の品番が存在する為、｢購買内製区分｣を変更出来ません。 $CR$上位品番の｢購買内製区分｣を見直してください。
            /// </summary>
            public const string W0465 = "W0465";
            /// <summary>
            /// 「在庫単位に対する数量」が最大値を超えています。数量を分割して受け入れてください。
            /// </summary>
            public const string W0466 = "W0466";
            /// <summary>
            /// 「在庫単位に対する数量」が最大値を超えています。数量を分割して出庫してください。
            /// </summary>
            public const string W0467 = "W0467";
            /// <summary>
            /// 「在庫単位に対する数量」が最大値を超えています。分割して振り替えてください。
            /// </summary>
            public const string W0468 = "W0468";
            /// <summary>
            /// 棚卸を実施するロケーションに予算単位が設定されていません。予算単位LOCマスタメンテナンスで設定してください。
            /// </summary>
            public const string W0469 = "W0469";
            /// <summary>
            /// 指定した条件に該当する在庫はありません。
            /// </summary>
            public const string W0470 = "W0470";
            /// <summary>
            /// 「表示開始日」を入力してください。
            /// </summary>
            public const string W0471 = "W0471";
            /// <summary>
            /// 「表示開始日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0472 = "W0472";
            /// <summary>
            /// 「変更後納期」を入力してください。
            /// </summary>
            public const string W0473 = "W0473";
            /// <summary>
            /// 「変更後納期」には当日以降の日付を指定してください。
            /// </summary>
            public const string W0474 = "W0474";
            /// <summary>
            /// 原材料在庫一覧データ作成処理が実行中のため、実行できません。
            /// </summary>
            public const string W0475 = "W0475";
            /// <summary>
            /// 「月度」を入力してください。
            /// </summary>
            public const string W0476 = "W0476";
            /// <summary>
            /// 購入品以外の「品番」は指定できません。
            /// </summary>
            public const string W0477 = "W0477";
            /// <summary>
            /// 前月より前の対象年月が指定されているため、データ作成処理を実行できません。$CR$データ作成を実行する場合は、対象年月に前月を設定してください。
            /// </summary>
            public const string W0478 = "W0478";
            /// <summary>
            /// 棚卸更新されていない棚卸実施単位が存在します。棚卸実施単位の状態を確認してください。
            /// </summary>
            public const string W0479 = "W0479";
            /// <summary>
            /// 開始されている棚卸実施単位が存在しません。棚卸原票を発行して、棚卸を開始してください。
            /// </summary>
            public const string W0480 = "W0480";
            /// <summary>
            /// 本締め済みのため、データ作成は実行できません。
            /// </summary>
            public const string W0481 = "W0481";
            /// <summary>
            /// 工場が選択されていません。工場を選択してください。
            /// </summary>
            public const string W0482 = "W0482";
            /// <summary>
            /// [顧客サービスコード]に存在する「顧客サービスコード」を入力してください。
            /// </summary>
            public const string W0483 = "W0483";
            /// <summary>
            /// 変更する「品番」「版数」「顧客サービスコード」を選択してください。
            /// </summary>
            public const string W0484 = "W0484";
            /// <summary>
            /// 削除する「品番」「版数」「顧客サービスコード」を選択してください。
            /// </summary>
            public const string W0485 = "W0485";
            /// <summary>
            /// 「ASC連絡日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0486 = "W0486";
            /// <summary>
            /// 間材の品目を入力してください。
            /// </summary>
            public const string W0487 = "W0487";
            /// <summary>
            /// 保全の品目を入力してください。
            /// </summary>
            public const string W0488 = "W0488";
            /// <summary>
            /// 直材の品目を入力してください。
            /// </summary>
            public const string W0489 = "W0489";
            /// <summary>
            /// 指定されている品番は、使用区分が発注停止であるため承認できません。
            /// </summary>
            public const string W0490 = "W0490";
            /// <summary>
            /// 指定されている品番は、削除フラグが立っているため承認できません。
            /// </summary>
            public const string W0491 = "W0491";
            /// <summary>
            /// 有効な購買単価が未設定の品番は指定できません。単価編集画面で購買単価を設定してください。
            /// </summary>
            public const string W0492 = "W0492";
            /// <summary>
            /// 「承認」と「却下」は一度に指定できません。どちらか一方を指定してください。
            /// </summary>
            public const string W0493 = "W0493";
            /// <summary>
            /// 処理対象の明細がありません。「承認」「却下」「差戻」を指定してください。
            /// </summary>
            public const string W0494 = "W0494";
            /// <summary>
            /// 追加対象の明細がありません。行追加してください。
            /// </summary>
            public const string W0495 = "W0495";
            /// <summary>
            /// 変更対象の明細がありません。行追加または行編集してください。
            /// </summary>
            public const string W0496 = "W0496";
            /// <summary>
            /// 取消対象が選択されていません。取消を実行する明細を選択してください。
            /// </summary>
            public const string W0497 = "W0497";
            /// <summary>
            /// 再印刷対象が選択されていません。再印刷を実行する明細を選択してください。
            /// </summary>
            public const string W0498 = "W0498";
            /// <summary>
            /// 承認済みの依頼は、行編集できません。承認済み以外の依頼を選択してください。
            /// </summary>
            public const string W0499 = "W0499";
            /// <summary>
            /// 「品番」に修繕費以外が指定されています。「品番」に修繕費の品番を指定してください。
            /// </summary>
            public const string W0500 = "W0500";
            /// <summary>
            /// 「品番」の発注ロットに1以下が設定されています。「品番」に発注ロットを設定してください。
            /// </summary>
            public const string W0501 = "W0501";
            /// <summary>
            /// 「要求日」を入力してください。
            /// </summary>
            public const string W0502 = "W0502";
            /// <summary>
            /// 保管場所が設定されていません。マスタLOC単位編集で保管場所を設定してください。
            /// </summary>
            public const string W0503 = "W0503";
            /// <summary>
            /// 「オーダ数」は、発注ロットの倍数を指定してください。
            /// </summary>
            public const string W0504 = "W0504";
            /// <summary>
            /// 要求日は、納期割れが発生する可能性があります。$CR$要求日または品番のリードタイムを確認してください。
            /// </summary>
            public const string W0505 = "W0505";
            /// <summary>
            /// 選択されている行は、既に登録されているため削除できません。$CR$行削除は、未登録の行を選択してください。
            /// </summary>
            public const string W0506 = "W0506";
            /// <summary>
            /// 変更,取消,参照/再印刷の場合は、「依頼No」「要求日」「品番」のいずれかを入力してください。
            /// </summary>
            public const string W0507 = "W0507";
            /// <summary>
            /// 「部材構成」に下位構成が存在しません。下位構成が存在する品番を入力してください。
            /// </summary>
            public const string W0508 = "W0508";
            /// <summary>
            /// 「要求日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0509 = "W0509";
            /// <summary>
            /// 発注済みの依頼に対して、「オーダ量」を増やすことはできません。$CR$「オーダ数」を減らしてください。
            /// </summary>
            public const string W0510 = "W0510";
            /// <summary>
            /// 「製品終了日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0511 = "W0511";
            /// <summary>
            /// テンプレートファイルの取得に失敗しました。$CR$管理者に連絡してください。
            /// </summary>
            public const string W0512 = "W0512";
            /// <summary>
            /// 構成品が購買品の場合、調達用の画面で変更して下さい。
            /// </summary>
            public const string W0513 = "W0513";
            /// <summary>
            /// 構成品が内製品の場合、技術用の画面で変更して下さい。
            /// </summary>
            public const string W0514 = "W0514";
            /// <summary>
            /// 親品番が直材でかつ購買品の場合、技術用の画面で変更して下さい。
            /// </summary>
            public const string W0515 = "W0515";
            /// <summary>
            /// 「ゾーンコード」を入力してください。
            /// </summary>
            public const string W0516 = "W0516";
            /// <summary>
            /// 「ゾーン名」を入力してください。
            /// </summary>
            public const string W0517 = "W0517";
            /// <summary>
            /// 「大工程」を入力してください。
            /// </summary>
            public const string W0518 = "W0518";
            /// <summary>
            /// 「原価ゾーングループ」を入力してください。
            /// </summary>
            public const string W0519 = "W0519";
            /// <summary>
            /// [区分明細マスタ]に存在する「大工程」を入力してください。
            /// </summary>
            public const string W0520 = "W0520";
            /// <summary>
            /// [区分明細マスタ]に存在する「原価ゾーングループ」を入力してください。
            /// </summary>
            public const string W0521 = "W0521";
            /// <summary>
            /// 指定されたゾーンは既に[ゾーンマスタ]に存在します。
            /// </summary>
            public const string W0522 = "W0522";
            /// <summary>
            /// [ゾーン・工程紐付マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0523 = "W0523";
            /// <summary>
            /// [ラインマスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0524 = "W0524";
            /// <summary>
            /// [ゾーンマスタ]に存在する「ゾーンコード」を入力してください。
            /// </summary>
            public const string W0525 = "W0525";
            /// <summary>
            /// [ラインマスタ]に存在する「ラインコード」を入力してください。
            /// </summary>
            public const string W0526 = "W0526";
            /// <summary>
            /// 「ラインコード」を入力してください。
            /// </summary>
            public const string W0527 = "W0527";
            /// <summary>
            /// 「ライン名」を入力してください。
            /// </summary>
            public const string W0528 = "W0528";
            /// <summary>
            /// 指定されたラインは既に[ラインマスタ]に存在します。
            /// </summary>
            public const string W0529 = "W0529";
            /// <summary>
            /// 「電池区分」を入力してください。
            /// </summary>
            public const string W0530 = "W0530";
            /// <summary>
            /// 「工程」を入力してください。
            /// </summary>
            public const string W0531 = "W0531";
            /// <summary>
            /// [工程マスタ]に存在する「工程」を入力してください。
            /// </summary>
            public const string W0532 = "W0532";
            /// <summary>
            /// [工程・号機紐付マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0533 = "W0533";
            /// <summary>
            /// 「号機」を入力してください。
            /// </summary>
            public const string W0534 = "W0534";
            /// <summary>
            /// [区分マスタ]に存在する「区分コード」を入力してください。
            /// </summary>
            public const string W0535 = "W0535";
            /// <summary>
            /// 「区分コード」を入力してください。
            /// </summary>
            public const string W0536 = "W0536";
            /// <summary>
            /// 「区分名」を入力してください。
            /// </summary>
            public const string W0537 = "W0537";
            /// <summary>
            /// 「区分明細コード」を入力してください。
            /// </summary>
            public const string W0538 = "W0538";
            /// <summary>
            /// 「区分明細名」を入力してください。
            /// </summary>
            public const string W0539 = "W0539";
            /// <summary>
            /// [ゾーン・予算単位紐付マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0540 = "W0540";
            /// <summary>
            /// [顧客購買ロケーションマスタ]に存在する「顧客購買ロケーション」を入力してください。
            /// </summary>
            public const string W0541 = "W0541";
            /// <summary>
            /// [顧客出荷先ロケーションマスタ]に存在する「納入場所」を入力してください。
            /// </summary>
            public const string W0542 = "W0542";
            /// <summary>
            /// [顧客品目マスタ]に存在する「顧客品番」を入力してください。
            /// </summary>
            public const string W0543 = "W0543";
            /// <summary>
            /// [車種マスタ]に存在する「車種」を入力してください。
            /// </summary>
            public const string W0544 = "W0544";
            /// <summary>
            /// 「顧客コード」を入力してください。
            /// </summary>
            public const string W0545 = "W0545";
            /// <summary>
            /// 「客先品番」を入力してください。
            /// </summary>
            public const string W0546 = "W0546";
            /// <summary>
            /// 「納入場所」を入力してください。
            /// </summary>
            public const string W0547 = "W0547";
            /// <summary>
            /// 「車種」を入力してください。
            /// </summary>
            public const string W0548 = "W0548";
            /// <summary>
            /// 指定された品番は既に[客先品番／車種紐付マスタ]に存在します。
            /// </summary>
            public const string W0549 = "W0549";
            /// <summary>
            /// [客先品番・ライン紐付マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0550 = "W0550";
            /// <summary>
            /// 「生産工場」を入力してください。
            /// </summary>
            public const string W0551 = "W0551";
            /// <summary>
            /// [マスタLOC]に存在する「生産工場」を入力してください。
            /// </summary>
            public const string W0552 = "W0552";
            /// <summary>
            /// 「代表ライン」を選択してください。
            /// </summary>
            public const string W0553 = "W0553";
            /// <summary>
            /// 「車種コード」を入力してください。
            /// </summary>
            public const string W0554 = "W0554";
            /// <summary>
            /// 指定された「車種コード」は既に[車種マスタ]に存在します。
            /// </summary>
            public const string W0555 = "W0555";
            /// <summary>
            /// [区分明細マスタ]に存在する「設置方向」を入力してください。
            /// </summary>
            public const string W0556 = "W0556";
            /// <summary>
            /// [車種品目マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0557 = "W0557";
            /// <summary>
            /// [客先品番／車種紐付けマスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0558 = "W0558";
            /// <summary>
            /// 「有効開始日」を入力してください。
            /// </summary>
            public const string W0559 = "W0559";
            /// <summary>
            /// 「設置方向」を入力してください。
            /// </summary>
            public const string W0560 = "W0560";
            /// <summary>
            /// [ユーザマスタ]に存在する「ログオンID」を入力してください。
            /// </summary>
            public const string W0561 = "W0561";
            /// <summary>
            /// 「予算単位(送り元)」を入力してください。
            /// </summary>
            public const string W0562 = "W0562";
            /// <summary>
            /// 「予算単位(送り先)」を入力してください。
            /// </summary>
            public const string W0563 = "W0563";
            /// <summary>
            /// [区分明細マスタ]に存在する「出荷先顧客コード」を入力してください。
            /// </summary>
            public const string W0564 = "W0564";
            /// <summary>
            /// [区分明細マスタ]に存在する「出荷先工区コード」を入力してください。
            /// </summary>
            public const string W0565 = "W0565";
            /// <summary>
            /// 「出荷先顧客コード」を入力してください。
            /// </summary>
            public const string W0566 = "W0566";
            /// <summary>
            /// 「出荷先工区コード」を入力してください。
            /// </summary>
            public const string W0567 = "W0567";
            /// <summary>
            /// 「納入場所コード」を入力してください。
            /// </summary>
            public const string W0568 = "W0568";
            /// <summary>
            /// 「納入場所名」を入力してください。
            /// </summary>
            public const string W0569 = "W0569";
            /// <summary>
            /// 「受入コード」を入力してください。
            /// </summary>
            public const string W0570 = "W0570";
            /// <summary>
            /// [区分明細マスタ]に存在する「グローバルエリアコード」を入力してください。
            /// </summary>
            public const string W0571 = "W0571";
            /// <summary>
            /// [区分明細マスタ]に存在する「地区」を入力してください。
            /// </summary>
            public const string W0572 = "W0572";
            /// <summary>
            /// [区分明細マスタ]に存在する「拠点コード」を入力してください。
            /// </summary>
            public const string W0573 = "W0573";
            /// <summary>
            /// [区分明細マスタ]に存在する「生産指示区分」を入力してください。
            /// </summary>
            public const string W0574 = "W0574";
            /// <summary>
            /// [顧客納入場所マスタ]に存在する「納入場所コード」を入力してください。
            /// </summary>
            public const string W0575 = "W0575";
            /// <summary>
            /// [区分明細マスタ]に存在する「識別」を入力してください。
            /// </summary>
            public const string W0576 = "W0576";
            /// <summary>
            /// 「客先品番(品名)」を選択してください。
            /// </summary>
            public const string W0577 = "W0577";
            /// <summary>
            /// [区分明細マスタ]に存在する「号口補給区分」を入力してください。
            /// </summary>
            public const string W0578 = "W0578";
            /// <summary>
            /// 「予約日」を入力してください。
            /// </summary>
            public const string W0579 = "W0579";
            /// <summary>
            /// 「予約日」には当月以降の日付を指定してください。
            /// </summary>
            public const string W0580 = "W0580";
            /// <summary>
            /// 「予約数」を入力してください。
            /// </summary>
            public const string W0581 = "W0581";
            /// <summary>
            /// 「予約残数」がマイナスになります。「予約数」「スポット数」を確認して下さい。
            /// </summary>
            public const string W0582 = "W0582";
            /// <summary>
            /// システム設定レコードの為、編集できません。
            /// </summary>
            public const string W0583 = "W0583";
            /// <summary>
            /// 「納入月度（開始）」を入力してください。
            /// </summary>
            public const string W0584 = "W0584";
            /// <summary>
            /// 「納入月度（終了）」を入力してください。
            /// </summary>
            public const string W0585 = "W0585";
            /// <summary>
            /// 「納入月度（開始）（終了）」の大小関係が正しくありません。
            /// </summary>
            public const string W0586 = "W0586";
            /// <summary>
            /// 「予約日（開始）」を入力してください。
            /// </summary>
            public const string W0587 = "W0587";
            /// <summary>
            /// 「予約日（終了）」を入力してください。
            /// </summary>
            public const string W0588 = "W0588";
            /// <summary>
            /// 「予約日（開始）（終了）」の大小関係が正しくありません。
            /// </summary>
            public const string W0589 = "W0589";
            /// <summary>
            /// 指定された予約情報は既に存在します。
            /// </summary>
            public const string W0590 = "W0590";
            /// <summary>
            /// コピーする明細がありません。検索条件を入力し、明細を表示してください。
            /// </summary>
            public const string W0591 = "W0591";
            /// <summary>
            /// 「トヨタ協定単価」を入力してください。
            /// </summary>
            public const string W0592 = "W0592";
            /// <summary>
            /// 「有効開始」を入力して下さい。
            /// </summary>
            public const string W0593 = "W0593";
            /// <summary>
            /// 「有効開始」には条件部の「有効開始」以降を入力してください。
            /// </summary>
            public const string W0595 = "W0595";
            /// <summary>
            /// 「有効開始」が重複しています。異なる年月を入力してください。
            /// </summary>
            public const string W0596 = "W0596";
            /// <summary>
            /// 登録する情報がありません。行追加または行編集してください。
            /// </summary>
            public const string W0597 = "W0597";
            /// <summary>
            /// 指定されたトヨタ協定単価情報は既に存在します。
            /// </summary>
            public const string W0598 = "W0598";
            /// <summary>
            /// 「指定月度」を入力してください。
            /// </summary>
            public const string W0599 = "W0599";
            /// <summary>
            /// 「比較対象月度」を入力してください。
            /// </summary>
            public const string W0600 = "W0600";
            /// <summary>
            /// 登録しようとした「納入場所コード」は既に登録済みです。
            /// </summary>
            public const string W0601 = "W0601";
            /// <summary>
            /// 「対象年月（開始）」を入力してください。
            /// </summary>
            public const string W0602 = "W0602";
            /// <summary>
            /// 「対象年月（終了）」を入力してください。
            /// </summary>
            public const string W0603 = "W0603";
            /// <summary>
            /// 「対象年月（開始）（終了）」の大小関係が正しくありません。
            /// </summary>
            public const string W0604 = "W0604";
            /// <summary>
            /// 「対象月度」を入力してください。
            /// </summary>
            public const string W0605 = "W0605";
            /// <summary>
            /// 「レート/相場」を入力してください。
            /// </summary>
            public const string W0606 = "W0606";
            /// <summary>
            /// 明細の「レート/相場」を入力してください。
            /// </summary>
            public const string W0607 = "W0607";
            /// <summary>
            /// 指定された調達費内訳基礎情報は既に存在します。
            /// </summary>
            public const string W0608 = "W0608";
            /// <summary>
            /// 参照／編集を行う出荷先顧客にチェックをしてください。
            /// </summary>
            public const string W0609 = "W0609";
            /// <summary>
            /// 参照／編集を行う出荷先工区にチェックをしてください。
            /// </summary>
            public const string W0610 = "W0610";
            /// <summary>
            /// 参照／編集を行う顧客納入場所を選択してください。
            /// </summary>
            public const string W0611 = "W0611";
            /// <summary>
            /// 入力された「対象年月」の期間には、PEVEカレンダが登録されていません。
            /// </summary>
            public const string W0612 = "W0612";
            /// <summary>
            /// [区分明細マスタ]に存在する「HV台数一覧グループコード」を入力してください。
            /// </summary>
            public const string W0613 = "W0613";
            /// <summary>
            /// [区分明細マスタ]に存在する「輸出区分」を入力してください。
            /// </summary>
            public const string W0614 = "W0614";
            /// <summary>
            /// 「HV台数一覧グループコード」を入力してください。
            /// </summary>
            public const string W0615 = "W0615";
            /// <summary>
            /// 「輸出区分」を入力してください。
            /// </summary>
            public const string W0616 = "W0616";
            /// <summary>
            /// 「HV台数一覧車種名」を入力してください。
            /// </summary>
            public const string W0617 = "W0617";
            /// <summary>
            /// [客先品番／車種紐付けマスタ]に該当のグループコードが登録されているため、削除できません。
            /// </summary>
            public const string W0618 = "W0618";
            /// <summary>
            /// [区分明細マスタ]に存在する「品種記号」を入力してください。
            /// </summary>
            public const string W0619 = "W0619";
            /// <summary>
            /// [区分明細マスタ]に存在する「正極活物質区分」を入力してください。
            /// </summary>
            public const string W0620 = "W0620";
            /// <summary>
            /// [区分明細マスタ]に存在する「正極Ni基板区分」を入力してください。
            /// </summary>
            public const string W0621 = "W0621";
            /// <summary>
            /// [区分明細マスタ]に存在する「負極板区分」を入力してください。
            /// </summary>
            public const string W0622 = "W0622";
            /// <summary>
            /// 「号口補給区分」を入力してください。
            /// </summary>
            public const string W0623 = "W0623";
            /// <summary>
            /// [区分明細マスタ]に存在する「単価内訳グループ」を入力してください。
            /// </summary>
            public const string W0624 = "W0624";
            /// <summary>
            /// 調達費内訳計算Excelで調達費内訳も含めて登録してください。
            /// </summary>
            public const string W0625 = "W0625";
            /// <summary>
            /// 「フォルダ／ファイル」を入力してください。
            /// </summary>
            public const string W0626 = "W0626";
            /// <summary>
            /// 「管理台帳登録名」を入力してください。
            /// </summary>
            public const string W0627 = "W0627";
            /// <summary>
            /// 「対象年月」が取込可能期間を過ぎています。取込可能な「対象年月」を入力してください。
            /// </summary>
            public const string W0628 = "W0628";
            /// <summary>
            /// 「対象年月」が未来月です。業務日付以前の「対象年月」を入力してください。
            /// </summary>
            public const string W0629 = "W0629";
            /// <summary>
            /// 存在するフォルダを指定してください。
            /// </summary>
            public const string W0630 = "W0630";
            /// <summary>
            /// 指定されたフォルダに取込対象ファイルが存在しません。ファイル名が指定の形式であるか確認してください。
            /// </summary>
            public const string W0631 = "W0631";
            /// <summary>
            /// 定型（倉庫名_顧客名_台帳区分_管理台帳_YYYYMM.xlsx）のファイル名を指定してください。
            /// </summary>
            public const string W0632 = "W0632";
            /// <summary>
            /// 画面の対象年月と同じファイル名を指定してください。
            /// </summary>
            public const string W0633 = "W0633";
            /// <summary>
            /// [区分明細マスタ]に存在する「倉庫名」のファイルを指定してください。
            /// </summary>
            public const string W0634 = "W0634";
            /// <summary>
            /// [汎用マスタ]に存在する「顧客名」のファイルを指定してください。
            /// </summary>
            public const string W0635 = "W0635";
            /// <summary>
            /// [区分明細マスタ]に存在する「台帳区分」のファイルを指定してください。
            /// </summary>
            public const string W0636 = "W0636";
            /// <summary>
            /// ファイルのオープンに失敗しました。ファイルが開かれている可能性があります。
            /// </summary>
            public const string W0637 = "W0637";
            /// <summary>
            /// 「倉庫名」を入力してください。
            /// </summary>
            public const string W0638 = "W0638";
            /// <summary>
            /// 「台帳区分」を入力してください。
            /// </summary>
            public const string W0639 = "W0639";
            /// <summary>
            /// 「収容数」を入力してください。
            /// </summary>
            public const string W0640 = "W0640";
            /// <summary>
            /// 「識別」を入力してください。
            /// </summary>
            public const string W0641 = "W0641";
            /// <summary>
            /// ファイル名の「対象年月」と同じ「対象年月」を入力してください。
            /// </summary>
            public const string W0642 = "W0642";
            /// <summary>
            /// ファイル名の「倉庫名」と同じ「倉庫名」を入力してください。
            /// </summary>
            public const string W0643 = "W0643";
            /// <summary>
            /// ファイル名の「台帳区分」と同じ「台帳区分」を入力してください。
            /// </summary>
            public const string W0644 = "W0644";
            /// <summary>
            /// 「対象年月」はYYYY/MM形式で入力してください。
            /// </summary>
            public const string W0645 = "W0645";
            /// <summary>
            /// 「収容数」は3桁以下の数値で入力してください。
            /// </summary>
            public const string W0646 = "W0646";
            /// <summary>
            /// [区分明細マスタ]に存在する「倉庫名」を入力してください。
            /// </summary>
            public const string W0647 = "W0647";
            /// <summary>
            /// [区分明細マスタ]に存在する「台帳区分」を入力してください。
            /// </summary>
            public const string W0648 = "W0648";
            /// <summary>
            /// [顧客品目マスタ]に存在する「客先品番」を入力してください。
            /// </summary>
            public const string W0649 = "W0649";
            /// <summary>
            /// [区分明細マスタ]に存在する「経由元（倉庫名）」を入力してください。
            /// </summary>
            public const string W0650 = "W0650";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「有償時品番」を入力してください。
            /// </summary>
            public const string W0651 = "W0651";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「振替時品番」を入力してください。
            /// </summary>
            public const string W0652 = "W0652";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「客先品番」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0653 = "W0653";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「有償時品番」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0654 = "W0654";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「振替時品番」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0655 = "W0655";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「客先品番」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0656 = "W0656";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「有償時品番」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0657 = "W0657";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「振替時品番」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0658 = "W0658";
            /// <summary>
            /// 明細のヘッダが、管理台帳名に対応していません。既定のフォーマットを使用してください。
            /// </summary>
            public const string W0659 = "W0659";
            /// <summary>
            /// 「入庫日」を入力してください。
            /// </summary>
            public const string W0660 = "W0660";
            /// <summary>
            /// 「生産日」はYYYY/MM/DD形式で入力してください。
            /// </summary>
            public const string W0661 = "W0661";
            /// <summary>
            /// 「入庫日」はYYYY/MM/DD形式で入力してください。
            /// </summary>
            public const string W0662 = "W0662";
            /// <summary>
            /// 「納入(到着)予定日」はYYYY/MM/DD形式で入力してください。
            /// </summary>
            public const string W0663 = "W0663";
            /// <summary>
            /// 「端数入出庫日」はYYYY/MM/DD形式で入力してください。
            /// </summary>
            public const string W0664 = "W0664";
            /// <summary>
            /// 「不良/保留発生日」はYYYY/MM/DD形式で入力してください。
            /// </summary>
            public const string W0665 = "W0665";
            /// <summary>
            /// 「受入」は半角2桁で入力してください。
            /// </summary>
            public const string W0666 = "W0666";
            /// <summary>
            /// 「便」は3桁以下の数値で入力してください。
            /// </summary>
            public const string W0667 = "W0667";
            /// <summary>
            /// 「端数入庫数」は数値で入力してください。
            /// </summary>
            public const string W0668 = "W0668";
            /// <summary>
            /// 「端数出庫数」は数値で入力してください。
            /// </summary>
            public const string W0669 = "W0669";
            /// <summary>
            /// 「不良数」は数値で入力してください。
            /// </summary>
            public const string W0670 = "W0670";
            /// <summary>
            /// 「不良」は○を入力してください。
            /// </summary>
            public const string W0671 = "W0671";
            /// <summary>
            /// 「有償切替」は○を入力してください。
            /// </summary>
            public const string W0672 = "W0672";
            /// <summary>
            /// 「その他振替」は○を入力してください。
            /// </summary>
            public const string W0673 = "W0673";
            /// <summary>
            /// 「対象年月」以前の「生産日」を入力してください。
            /// </summary>
            public const string W0674 = "W0674";
            /// <summary>
            /// 「対象年月」以前の「入庫日」を入力してください。
            /// </summary>
            public const string W0675 = "W0675";
            /// <summary>
            /// 「対象年月」以前の「納入(到着)予定日」を入力してください。
            /// </summary>
            public const string W0676 = "W0676";
            /// <summary>
            /// 「対象年月」以前の「端数入出庫日」を入力してください。
            /// </summary>
            public const string W0677 = "W0677";
            /// <summary>
            /// 「対象年月」以前の「不良/保留発生日」を入力してください。
            /// </summary>
            public const string W0678 = "W0678";
            /// <summary>
            /// [顧客納入場所マスタ]に存在する「納入場所略名」を入力してください。
            /// </summary>
            public const string W0679 = "W0679";
            /// <summary>
            /// [顧客納入場所マスタ]に存在する「受入」を入力してください。
            /// </summary>
            public const string W0680 = "W0680";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「客先品番」「納入場所」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0681 = "W0681";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「有償時品番」「納入場所」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0682 = "W0682";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「振替時品番」「納入場所」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0683 = "W0683";
            /// <summary>
            /// [顧客納入場所マスタ]に存在する「納入場所略名」「受入」の組合せを入力してください。
            /// </summary>
            public const string W0684 = "W0684";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「客先品番」「納入場所」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0685 = "W0685";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「有償時品番」「納入場所」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0686 = "W0686";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「振替時品番」「納入場所」「生産工場」の組合せを入力してください。
            /// </summary>
            public const string W0687 = "W0687";
            /// <summary>
            /// 「不良/保留発生日」は、「納入場所」が「保留」の場合に入力してください。
            /// </summary>
            public const string W0688 = "W0688";
            /// <summary>
            /// 「不良数」は、「納入場所」が「保留」の場合に入力してください。
            /// </summary>
            public const string W0689 = "W0689";
            /// <summary>
            /// 「不良」は、「納入場所」が「保留」の場合に入力してください。
            /// </summary>
            public const string W0690 = "W0690";
            /// <summary>
            /// 「納入場所」が「保留」以外の場合、「納入(到着)予定日」を入力してください。
            /// </summary>
            public const string W0691 = "W0691";
            /// <summary>
            /// 「納入場所」がリストボックスに存在しない場合、「納入(到着)予定日」を入力してください。
            /// </summary>
            public const string W0692 = "W0692";
            /// <summary>
            /// 「納入場所」が「端数生産/載替」の場合、「No」には前の行と同一の「No」を入力してください。
            /// </summary>
            public const string W0693 = "W0693";
            /// <summary>
            /// 「納入場所」が「端数生産/載替」「自家消費」「不良廃棄」「試作」「補給切替」の場合、「端数入出庫日」を入力してください。
            /// </summary>
            public const string W0694 = "W0694";
            /// <summary>
            /// 「納入場所」が「端数生産/載替」の場合、「端数入庫数」を入力してください。
            /// </summary>
            public const string W0695 = "W0695";
            /// <summary>
            /// 「納入場所」が「自家消費」「不良廃棄」「試作」「補給切替」の場合、「端数出庫数」を入力してください。
            /// </summary>
            public const string W0696 = "W0696";
            /// <summary>
            /// 「有償切替」を入力する場合、リストボックスに存在しない「納入場所」を入力してください。
            /// </summary>
            public const string W0697 = "W0697";
            /// <summary>
            /// 「その他振替」を入力する場合、リストボックスに存在しない「納入場所」を入力してください。
            /// </summary>
            public const string W0698 = "W0698";
            /// <summary>
            /// 「納入場所」が「端数生産/載替」「保留」「自家消費」「不良廃棄」「補給切替」以外の場合、「便」を入力してください。
            /// </summary>
            public const string W0699 = "W0699";
            /// <summary>
            /// 「納入場所」が「端数生産/載替」「保留」「自家消費」「不良廃棄」「補給切替」以外の場合、「受入」を入力してください。
            /// </summary>
            public const string W0700 = "W0700";
            /// <summary>
            /// 「No」は1からの連番（前の行と同一は可能）で入力してください。
            /// </summary>
            public const string W0701 = "W0701";
            /// <summary>
            /// 「No」が同一の場合、「生産日」「リターナブルNo」は同じ組合せで入力してください。
            /// </summary>
            public const string W0702 = "W0702";
            /// <summary>
            /// 「生産日」「リターナブルNo」の組合せが同一の場合、同じ「No」を入力してください。
            /// </summary>
            public const string W0703 = "W0703";
            /// <summary>
            /// 「有償切替」が入力されています。ヘッダの「有償時品番」を入力してください。
            /// </summary>
            public const string W0704 = "W0704";
            /// <summary>
            /// 「端数入庫数」は「収容数」未満を入力してください。
            /// </summary>
            public const string W0705 = "W0705";
            /// <summary>
            /// 「端数出庫数」は「収容数」以下を入力してください。
            /// </summary>
            public const string W0706 = "W0706";
            /// <summary>
            /// 「不良数」は「収容数」以下を入力してください。
            /// </summary>
            public const string W0707 = "W0707";
            /// <summary>
            /// 「納入(到着)予定日」を入力する場合、「納入場所」は「保留」以外を入力してください。
            /// </summary>
            public const string W0708 = "W0708";
            /// <summary>
            /// 「有償切替」と「その他振替」の両方には入力できません。どちらか一方にのみ入力してください。
            /// </summary>
            public const string W0709 = "W0709";
            /// <summary>
            /// 入庫数より出荷数が多く入力されています。入庫数以下の出荷数を入力してください。
            /// </summary>
            public const string W0710 = "W0710";
            /// <summary>
            /// 最終登録日時一覧のエラー行（背景色赤色）を選択してください。
            /// </summary>
            public const string W0711 = "W0711";
            /// <summary>
            /// 原価連携仕掛品収支の原価連携・会計連携がされています。
            /// </summary>
            public const string W0712 = "W0712";
            /// <summary>
            /// 原価連携材料収支の原価連携・会計連携がされています。
            /// </summary>
            public const string W0713 = "W0713";
            /// <summary>
            /// 「基準年月」を入力してください。
            /// </summary>
            public const string W0714 = "W0714";
            /// <summary>
            /// 「対象日」を入力してください。
            /// </summary>
            public const string W0715 = "W0715";
            /// <summary>
            /// [客先品番／ライン紐付マスタ]に存在する「ライン」を入力してください。
            /// </summary>
            public const string W0716 = "W0716";
            /// <summary>
            /// 「購買担当者」を入力してください。
            /// </summary>
            public const string W0717 = "W0717";
            /// <summary>
            /// 「月度数」と「日単位の合計数」が一致しません。納入数を確認してください。
            /// </summary>
            public const string W0718 = "W0718";
            /// <summary>
            /// 手書き品番は指定できません。「品番」を指定し直してください。
            /// </summary>
            public const string W0719 = "W0719";
            /// <summary>
            /// [顧客品目マスタ]に存在する「品番」「版数」を入力してください。
            /// </summary>
            public const string W0720 = "W0720";
            /// <summary>
            /// 「有効開始日」「最終納入日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0721 = "W0721";
            /// <summary>
            /// 「対象ファイル」を選択して下さい。
            /// </summary>
            public const string W0722 = "W0722";
            /// <summary>
            /// 対象ファイルにデータが存在しません。
            /// </summary>
            public const string W0723 = "W0723";
            /// <summary>
            /// [車種品目マスタ]に存在する「車種」を入力してください。
            /// </summary>
            public const string W0724 = "W0724";
            /// <summary>
            /// [車種品目マスタ]に存在する「品番」「版数」を入力してください。
            /// </summary>
            public const string W0725 = "W0725";
            /// <summary>
            /// 「数量」が「予約残合計」を超えています。「数量」は「予約残合計」以下で入力してください。
            /// </summary>
            public const string W0726 = "W0726";
            /// <summary>
            /// 「比較対象月度」には「指定月度」の前月以前の値を入力してください。
            /// </summary>
            public const string W0727 = "W0727";
            /// <summary>
            /// 材料の品番は指定できません。「品番」を入力し直してください。
            /// </summary>
            public const string W0728 = "W0728";
            /// <summary>
            /// 仕掛品の単価は0では登録できません。「単価」を入力し直してください。
            /// </summary>
            public const string W0729 = "W0729";
            /// <summary>
            /// [品目仕入先相互参照価格]に存在する「品目」「版数」「仕入先」の組み合わせを入力してください。
            /// </summary>
            public const string W0730 = "W0730";
            /// <summary>
            /// 「ゾーンコード」は、「品番区分」が仕掛品の場合のみ入力可能です。
            /// </summary>
            public const string W0731 = "W0731";
            /// <summary>
            /// 「品種記号」は、「ゾーンコード」がA、AA、S、Bのいずれかの場合のみ入力可能です。
            /// </summary>
            public const string W0732 = "W0732";
            /// <summary>
            /// 「正極活物質区分」は、「ゾーンコード」が基板、(練合：ファントム設定)、充填、単板、セパのいずれかの場合のみ入力可能です。
            /// </summary>
            public const string W0733 = "W0733";
            /// <summary>
            /// 「正極Ni基板区分」は、「ゾーンコード」が基板、(練合：ファントム設定)、充填、単板、セパのいずれかの場合のみ入力可能です。
            /// </summary>
            public const string W0734 = "W0734";
            /// <summary>
            /// 「負極板区分」は、「ゾーンコード」が粉砕、塗着、圧延、単板のいずれかの場合のみ入力可能です。
            /// </summary>
            public const string W0735 = "W0735";
            /// <summary>
            /// 「単価内訳グループ」は、購入品かつ直材の場合のみ入力可能です。
            /// </summary>
            public const string W0736 = "W0736";
            /// <summary>
            /// 「予約発注管理フラグ」は、購入品かつ直材の場合のみ入力可能です。
            /// </summary>
            public const string W0737 = "W0737";
            /// <summary>
            /// 「単量比率」は、購入品かつ直材の場合のみ入力可能です。
            /// </summary>
            public const string W0738 = "W0738";
            /// <summary>
            /// 「単量比率」は、0.00から99.99の範囲で入力してください。
            /// </summary>
            public const string W0739 = "W0739";
            /// <summary>
            /// 無償支給されていない月度の予約情報を削除してください。
            /// </summary>
            public const string W0740 = "W0740";
            /// <summary>
            /// 該当の収支データが存在しません。条件を変更し、再度実行してください。
            /// </summary>
            public const string W0741 = "W0741";
            /// <summary>
            /// 「内示登録名」、または「納入計画登録名」を選択してください。
            /// </summary>
            public const string W0742 = "W0742";
            /// <summary>
            /// 「その他振替」が入力されています。ヘッダの「振替時品番」を入力してください。
            /// </summary>
            public const string W0743 = "W0743";
            /// <summary>
            /// 「比較対象」には、対応する「対象年月」「登録名」を入力してください。
            /// </summary>
            public const string W0744 = "W0744";
            /// <summary>
            /// 「納入計画登録名」を入力してください。
            /// </summary>
            public const string W0745 = "W0745";
            /// <summary>
            /// 指定された納入計画登録名は既に[納入計画ヘッダ]に存在します。
            /// </summary>
            public const string W0746 = "W0746";
            /// <summary>
            /// 対象ファイルに選択されたシート名が存在しません。$CR$管理台帳の取込でエラーになったファイルを取込時のフォルダに置いてください。
            /// </summary>
            public const string W0747 = "W0747";
            /// <summary>
            /// システム設定されている区分は削除できません。
            /// </summary>
            public const string W0748 = "W0748";
            /// <summary>
            /// 生産計画ExcelのセルA1には、「処理年」を設定してください。
            /// </summary>
            public const string W0749 = "W0749";
            /// <summary>
            /// 生産計画ExcelのセルA2には、「処理月」を設定してください。
            /// </summary>
            public const string W0750 = "W0750";
            /// <summary>
            /// 生産計画ExcelのセルC1には、「マスタロケーション」を設定してください。
            /// </summary>
            public const string W0751 = "W0751";
            /// <summary>
            /// 生産計画ExcelのセルC2には、「テーブル取得キー」を設定してください。
            /// </summary>
            public const string W0752 = "W0752";
            /// <summary>
            /// 「顧客名」が「トヨタ」の場合は、「納入場所」に「補給切替」は入力できません。その他の納入場所を入力してください。
            /// </summary>
            public const string W0753 = "W0753";
            /// <summary>
            /// 指定されたフォルダにファイルが存在しません。
            /// </summary>
            public const string W0754 = "W0754";
            /// <summary>
            /// 納入計画の追加・修正後に登録処理が実行されていません。$CR$登録名を入力して、登録処理を実行してください。
            /// </summary>
            public const string W0755 = "W0755";
            /// <summary>
            /// 入出庫台帳出力対象の顧客名が[汎用マスタ]に登録されていません。$CR$[汎用マスタ]に入出庫台帳出力対象の顧客名を登録してください。
            /// </summary>
            public const string W0756 = "W0756";
            /// <summary>
            /// 入出庫台帳出力対象の台帳区分が[区分明細マスタ]に登録されていません。$CR$[区分明細マスタ]に入出庫台帳出力対象の台帳区分を登録してください。
            /// </summary>
            public const string W0757 = "W0757";
            /// <summary>
            /// 管理台帳が正常に取込まれていません。管理台帳取込を実施してください。
            /// </summary>
            public const string W0758 = "W0758";
            /// <summary>
            /// 入出庫台帳出力用テンプレートパスが[汎用マスタ]に登録されていません。$CR$[汎用マスタ]に入出庫台帳出力用テンプレートパスを登録してください。
            /// </summary>
            public const string W0759 = "W0759";
            /// <summary>
            /// 「倉庫」は、1件以上指定してください。
            /// </summary>
            public const string W0760 = "W0760";
            /// <summary>
            /// 「出力フォルダ」を入力してください。
            /// </summary>
            public const string W0761 = "W0761";
            /// <summary>
            /// 指定された「対象年月」、「倉庫」の組合せで、管理台帳は取込まれていません。$CR$管理台帳取込を実施した組合せを指定してください。
            /// </summary>
            public const string W0762 = "W0762";
            /// <summary>
            /// [汎用マスタ]の入出庫台帳出力用テンプレートパスにファイルが存在しません。$CR$指定のパスに入出庫台帳出力用テンプレートファイルを置いてください。
            /// </summary>
            public const string W0763 = "W0763";
            /// <summary>
            /// 「出力フォルダ」に既に入出庫台帳が存在します。出力フォルダを変更してください。
            /// </summary>
            public const string W0764 = "W0764";
            /// <summary>
            /// 収支表データ（材料）の作成で警告が発生しました。システム管理者に問い合わせてください
            /// </summary>
            public const string W0765 = "W0765";
            /// <summary>
            /// 収支表データ（仕掛品）の作成で警告が発生しました。システム管理者に問い合わてください。
            /// </summary>
            public const string W0766 = "W0766";
            /// <summary>
            /// 仕入先、品番、購買担当者のどれか１つは検索条件として設定してください。
            /// </summary>
            public const string W0767 = "W0767";
            /// <summary>
            /// 「内示年月（開始）」を入力してください。
            /// </summary>
            public const string W0768 = "W0768";
            /// <summary>
            /// 「内示年月（終了）」を入力してください。
            /// </summary>
            public const string W0769 = "W0769";
            /// <summary>
            /// 「内示年月（開始）（終了）」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0770 = "W0770";
            /// <summary>
            /// 「業務区分」を選択してください。
            /// </summary>
            public const string W0771 = "W0771";
            /// <summary>
            /// [ゾーン予算単位紐付マスタ]に存在する「予算単位」を入力してください。
            /// </summary>
            public const string W0772 = "W0772";
            /// <summary>
            /// 「予算単位(送り元)」と異なる「予算単位（送り先）」を入力してください。
            /// </summary>
            public const string W0773 = "W0773";
            /// <summary>
            /// 「対象ファイル」を入力してください。
            /// </summary>
            public const string W0774 = "W0774";
            /// <summary>
            /// 「ＨＶ台数一覧区分」が存在しません。
            /// </summary>
            public const string W0775 = "W0775";
            /// <summary>
            /// 内示ファイルに「基準年月」が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0776 = "W0776";
            /// <summary>
            /// 内示ファイルに存在しない「基準年月」があります。内示ファイルを確認してください。
            /// </summary>
            public const string W0777 = "W0777";
            /// <summary>
            /// 内示ファイルに有効月が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0778 = "W0778";
            /// <summary>
            /// 内示ファイルに存在しない「内示日付」があります。内示ファイルを確認してください。
            /// </summary>
            public const string W0779 = "W0779";
            /// <summary>
            /// 内示ファイルの「車種名」が[HV台数一覧車種マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0780 = "W0780";
            /// <summary>
            /// 内示ファイルに「計画数」が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0781 = "W0781";
            /// <summary>
            /// 内示ファイルの「計画数」に数値以外が含まれています。内示ファイルを確認してください。
            /// </summary>
            public const string W0782 = "W0782";
            /// <summary>
            /// 内示ファイルの「計画数」が11桁以下ではありません。内示ファイルを確認してください。
            /// </summary>
            public const string W0783 = "W0783";
            /// <summary>
            /// 対象ファイル内の「月別合計数」と「納入数」の集計結果が一致しません。
            /// </summary>
            public const string W0784 = "W0784";
            /// <summary>
            /// 「対象年月」のカレンダを登録して下さい。
            /// </summary>
            public const string W0785 = "W0785";
            /// <summary>
            /// 「対象年月」のカレンダに稼働日を設定して下さい。
            /// </summary>
            public const string W0786 = "W0786";
            /// <summary>
            /// 「月別合計数」が「収容数」の倍数ではありません。
            /// </summary>
            public const string W0787 = "W0787";
            /// <summary>
            /// 指定された内示登録名は既に存在します。
            /// </summary>
            public const string W0788 = "W0788";
            /// <summary>
            /// 内示ファイルの「得意先品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0789 = "W0789";
            /// <summary>
            /// 内示ファイルの「松下品番」が[品目マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0790 = "W0790";
            /// <summary>
            /// 内示ファイルに「処理日付」が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0791 = "W0791";
            /// <summary>
            /// 内示ファイルに存在しない「処理日付」があります。内示ファイルを確認してください。
            /// </summary>
            public const string W0792 = "W0792";
            /// <summary>
            /// 内示ファイルに「登録年月日」が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0793 = "W0793";
            /// <summary>
            /// 内示ファイルに存在しない「登録年月日」があります。内示ファイルを確認してください。
            /// </summary>
            public const string W0794 = "W0794";
            /// <summary>
            /// 内示ファイルに「発行日」が存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0795 = "W0795";
            /// <summary>
            /// 内示ファイルに存在しない「発行日」があります。内示ファイルを確認してください。
            /// </summary>
            public const string W0796 = "W0796";
            /// <summary>
            /// 検索条件を指定してください。
            /// </summary>
            public const string W0797 = "W0797";
            /// <summary>
            /// [区分明細マスタ]に存在する「現在位置」を入力してください。
            /// </summary>
            public const string W0798 = "W0798";
            /// <summary>
            /// [区分明細マスタ]に存在する「賞味期限」を入力してください。
            /// </summary>
            public const string W0799 = "W0799";
            /// <summary>
            /// [区分明細マスタ]に存在する「経由先（倉庫名）」を入力してください。
            /// </summary>
            public const string W0800 = "W0800";
            /// <summary>
            /// 「納入場所」が「保留」の場合、同一明細Noの先頭行も「保留」を入力してください。
            /// </summary>
            public const string W0801 = "W0801";
            /// <summary>
            /// 「項目」を入力してください。
            /// </summary>
            public const string W0802 = "W0802";
            /// <summary>
            /// [区分明細マスタ]に存在する「項目」を入力してください。
            /// </summary>
            public const string W0803 = "W0803";
            /// <summary>
            /// 「対象年月」に存在する年月を入力してください。
            /// </summary>
            public const string W0804 = "W0804";
            /// <summary>
            /// Excelシートのセル「A1」には「処理年」を入力してください。
            /// </summary>
            public const string W0805 = "W0805";
            /// <summary>
            /// Excelシートのセル「A2」には「処理月」を入力してください。
            /// </summary>
            public const string W0806 = "W0806";
            /// <summary>
            /// Excelシートのセル「C1」には「マスタロケーション」を入力してください。
            /// </summary>
            public const string W0807 = "W0807";
            /// <summary>
            /// Excelシートのセル「C2」には「テーブル取得キー」を入力してください。
            /// </summary>
            public const string W0808 = "W0808";
            /// <summary>
            /// 「納入(到着)予定日」を入力する場合、リストボックスに存在しない「納入場所」を入力してください。
            /// </summary>
            public const string W0809 = "W0809";
            /// <summary>
            /// 「端数入出庫日」を入力する場合、「納入場所」は「端数生産/載替」「自家消費」「不良廃棄」「試作」「補給切替」のいずれかを入力してください。
            /// </summary>
            public const string W0810 = "W0810";
            /// <summary>
            /// 「端数入庫数」を入力する場合は、「納入場所」は「端数生産/載替」を入力してください。
            /// </summary>
            public const string W0811 = "W0811";
            /// <summary>
            /// 計画実績差一覧用テンプレートパスが[汎用マスタ]に登録されていません。$CR$[汎用マスタ]に計画実績差一覧用テンプレートパスを登録してください。
            /// </summary>
            public const string W0812 = "W0812";
            /// <summary>
            /// 「端数出庫数」を入力する場合、「納入場所」は「自家消費」「不良廃棄」「試作」「補給切替」のいずれかを入力してください。
            /// </summary>
            public const string W0813 = "W0813";
            /// <summary>
            /// 対象ファイルが存在しません。管理台帳の取込でエラーになったファイルを取込時のフォルダに置いてください。
            /// </summary>
            public const string W0814 = "W0814";
            /// <summary>
            /// 「号口/補給」を選択してください。
            /// </summary>
            public const string W0815 = "W0815";
            /// <summary>
            /// [汎用マスタ]の計画実績差一覧用テンプレートパスにファイルが存在しません。$CR$指定のパスに計画実績差一覧用テンプレートファイルを置いてください。
            /// </summary>
            public const string W0816 = "W0816";
            /// <summary>
            /// 条件に該当する内示情報が存在しません。条件を変更してください。
            /// </summary>
            public const string W0817 = "W0817";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「客先品番」「納入場所」「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0818 = "W0818";
            /// <summary>
            /// 「最終納入日」以降は、「納入数」の入力はできません。$CR$「納入数」を確認してください。
            /// </summary>
            public const string W0819 = "W0819";
            /// <summary>
            /// 「換算基準車種」を入力してください。
            /// </summary>
            public const string W0820 = "W0820";
            /// <summary>
            /// 「パック賞味期限(危険)」には1以上の数値を入力してください。
            /// </summary>
            public const string W0821 = "W0821";
            /// <summary>
            /// 「パック賞味期限(警告)」には1以上の数値を入力してください。
            /// </summary>
            public const string W0822 = "W0822";
            /// <summary>
            /// Excelシートには、検索キーワード「車種」を設定してください。
            /// </summary>
            public const string W0823 = "W0823";
            /// <summary>
            /// Excelシートには、検索キーワード「識別」を設定してください。
            /// </summary>
            public const string W0824 = "W0824";
            /// <summary>
            /// Excelシートには、検索キーワード「受入」を設定してください。
            /// </summary>
            public const string W0825 = "W0825";
            /// <summary>
            /// Excelシートには、検索キーワード「合計」を設定してください。
            /// </summary>
            public const string W0826 = "W0826";
            /// <summary>
            /// 指定したフォルダのExcelファイルは更新されませんでした。確認してください。
            /// </summary>
            public const string W0827 = "W0827";
            /// <summary>
            /// 当月の内示で、納入計画へ未出力のデータがあります。確認してください。
            /// </summary>
            public const string W0828 = "W0828";
            /// <summary>
            /// [納入計画明細]が存在するため、削除できません。
            /// </summary>
            public const string W0829 = "W0829";
            /// <summary>
            /// [入庫実績]が存在するため、削除できません。
            /// </summary>
            public const string W0830 = "W0830";
            /// <summary>
            /// 「生産日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0831 = "W0831";
            /// <summary>
            /// 「リターナブルNo」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0832 = "W0832";
            /// <summary>
            /// 「納入(到着）予定日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0833 = "W0833";
            /// <summary>
            /// 「入庫日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0834 = "W0834";
            /// <summary>
            /// 「内示年月」は6ヶ月以内の期間を指定してください。
            /// </summary>
            public const string W0835 = "W0835";
            /// <summary>
            /// 「納入場所」が「保留」の場合、「不良/保留発生日」を入力してください。
            /// </summary>
            public const string W0836 = "W0836";
            /// <summary>
            /// １つの予算単位が複数のゾーンに紐付けられています。
            /// </summary>
            public const string W0837 = "W0837";
            /// <summary>
            /// 予算単位が他のゾーンと重複しています。
            /// </summary>
            public const string W0838 = "W0838";
            /// <summary>
            /// [購買担当者]に存在する「購買担当者」を入力してください。
            /// </summary>
            public const string W0839 = "W0839";
            /// <summary>
            /// 日割を行う月の「月度数」を入力してください。
            /// </summary>
            public const string W0840 = "W0840";
            /// <summary>
            /// 「最終納入日」が設定されている為、日割できませんでした。$CR$「納入数」を手入力してください。
            /// </summary>
            public const string W0841 = "W0841";
            /// <summary>
            /// 「パック賞味期限(警告)」「パック賞味期限(危険)」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0842 = "W0842";
            /// <summary>
            /// 「拘束数」を入力してください。
            /// </summary>
            public const string W0843 = "W0843";
            /// <summary>
            /// 「出力フォルダ」が存在しません。$CR$出力フォルダを確認してください。
            /// </summary>
            public const string W0845 = "W0845";
            /// <summary>
            /// 「出力フォルダ」に既に月度台数一覧が存在します。出力フォルダを変更してください。
            /// </summary>
            public const string W0846 = "W0846";
            /// <summary>
            /// 「納入月度」を入力してください。
            /// </summary>
            public const string W0847 = "W0847";
            /// <summary>
            /// 「生産計画格納フォルダ」を入力してください。
            /// </summary>
            public const string W0848 = "W0848";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「客先品番」を入力してください。
            /// </summary>
            public const string W0849 = "W0849";
            /// <summary>
            /// 「生産計画ファイル」が他アプリケーションで使用されています。他アプリケーション使用終了後再実行して下さい。
            /// </summary>
            public const string W0850 = "W0850";
            /// <summary>
            /// [区分明細マスタ]に存在する「担当者」を入力してください。
            /// </summary>
            public const string W0851 = "W0851";
            /// <summary>
            /// [区分明細マスタ]に存在する「単位」を入力してください。
            /// </summary>
            public const string W0852 = "W0852";
            /// <summary>
            /// Excelシートには、検索キーワードを設定してください。
            /// </summary>
            public const string W0853 = "W0853";
            /// <summary>
            /// [区分明細マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0854 = "W0854";
            /// <summary>
            /// [工程完成品送り先マスタ]が存在するため、削除できません。
            /// </summary>
            public const string W0855 = "W0855";
            /// <summary>
            /// 「年月(①,②)」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0856 = "W0856";
            /// <summary>
            /// 「予算単位（送り先）」には出庫可能な予算単位（ゾーン）を入力してください。
            /// </summary>
            public const string W0857 = "W0857";
            /// <summary>
            /// 「納入場所略名」を入力してください。
            /// </summary>
            public const string W0858 = "W0858";
            /// <summary>
            /// 「内示登録名」を入力してください。
            /// </summary>
            public const string W0859 = "W0859";
            /// <summary>
            /// 「対象日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W0860 = "W0860";
            /// <summary>
            /// 「有効開始」には、1800/1～2099/12までの年月を指定してください。
            /// </summary>
            public const string W0861 = "W0861";
            /// <summary>
            /// 「対象月度」には、1800/1～2099/12までの年月を指定してください。
            /// </summary>
            public const string W0862 = "W0862";
            /// <summary>
            /// 会社コードが「会社コード」と異なります。調達費内訳CSVに存在する「会社コード」を入力してください。
            /// </summary>
            public const string W0863 = "W0863";
            /// <summary>
            /// 「生産指示区分」を入力してください。
            /// </summary>
            public const string W0864 = "W0864";
            /// <summary>
            /// 「計画担当者」を入力してください。
            /// </summary>
            public const string W0865 = "W0865";
            /// <summary>
            /// [車種マスタ]に存在する「拘束数」を入力してください。
            /// </summary>
            public const string W0866 = "W0866";
            /// <summary>
            /// 「数量」に小数部が存在します。「数量」を確認してください。
            /// </summary>
            public const string W0867 = "W0867";
            /// <summary>
            /// 「棚卸原票発行日」が当月でないため、発行できません。
            /// </summary>
            public const string W0868 = "W0868";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「車種」「識別」の組合せを入力してください。
            /// </summary>
            public const string W0869 = "W0869";
            /// <summary>
            /// 「指定月度」には前月以前の値を入力してください。
            /// </summary>
            public const string W0870 = "W0870";
            /// <summary>
            /// 「計画数」が非稼働日に設定されています。
            /// </summary>
            public const string W0871 = "W0871";
            /// <summary>
            /// 登録最大件数を超えているため、登録できません。
            /// </summary>
            public const string W0872 = "W0872";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に複数の代表フラグが設定されています。$CR$同一グループ内で代表フラグは１件のみ設定してください。
            /// </summary>
            public const string W0873 = "W0873";
            /// <summary>
            /// 編集権限をもった業務区分を選択してください。
            /// </summary>
            public const string W0874 = "W0874";
            /// <summary>
            /// ダウンロードファイル名を変更するときは、「{0}」を残してください。
            /// </summary>
            public const string W0875 = "W0875";
            /// <summary>
            /// 「組織」を入力してください。
            /// </summary>
            public const string W0876 = "W0876";
            /// <summary>
            /// [組織]に存在する「組織コード」を入力してください。
            /// </summary>
            public const string W0877 = "W0877";
            /// <summary>
            /// 「年月」を入力してください。
            /// </summary>
            public const string W0878 = "W0878";
            /// <summary>
            /// 「年月」には、1800/1～2099/12までの年月を指定してください。
            /// </summary>
            public const string W0879 = "W0879";
            /// <summary>
            /// 計画完了停止期間を登録して下さい。
            /// </summary>
            public const string W0880 = "W0880";
            /// <summary>
            /// 「停止日」を入力してください。
            /// </summary>
            public const string W0881 = "W0881";
            /// <summary>
            /// 「開始日」を入力してください。
            /// </summary>
            public const string W0882 = "W0882";
            /// <summary>
            /// 「停止日」「開始日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0883 = "W0883";
            /// <summary>
            /// 該当の収支データが存在しません。指示月度を確認してください。
            /// </summary>
            public const string W0884 = "W0884";
            /// <summary>
            /// 「有償時品番」と異なる「振替時品番」を入力してください。
            /// </summary>
            public const string W0885 = "W0885";
            /// <summary>
            /// 「リターナブルNo」を入力してください。
            /// </summary>
            public const string W0886 = "W0886";
            /// <summary>
            /// 「リターナブルNo」は5桁以下の整数で入力してください。
            /// </summary>
            public const string W0887 = "W0887";
            /// <summary>
            /// 該当する仕掛振替消費のデータが存在しません。「数量」または入力内容を確認してください。
            /// </summary>
            public const string W0888 = "W0888";
            /// <summary>
            /// 「受入」を入力する場合、リストボックスに存在しない「納入場所」を入力するか「試作」を入力してください。
            /// </summary>
            public const string W0889 = "W0889";
            /// <summary>
            /// 「便」を入力する場合、リストボックスに存在しない「納入場所」を入力するか「試作」を入力してください。
            /// </summary>
            public const string W0890 = "W0890";
            /// <summary>
            /// 「生産工場」「車種」「識別」「客先品番(有償時品番)」が重複しないように入力してください。
            /// </summary>
            public const string W0891 = "W0891";
            /// <summary>
            /// 「返品数量」が「受入数」を超えています。「返品数量」は「受入数」以下で入力してください。
            /// </summary>
            public const string W0892 = "W0892";
            /// <summary>
            /// 返品を行うデータの「返品」にチェックを入れてください。
            /// </summary>
            public const string W0893 = "W0893";
            /// <summary>
            /// 同一明細No内では日付が時系列に並ぶよう入力してください。
            /// </summary>
            public const string W0894 = "W0894";
            /// <summary>
            /// 「No」が同一の場合、「生産日」「入庫日」は同じ組合せで入力してください。
            /// </summary>
            public const string W0895 = "W0895";
            /// <summary>
            /// Excelシートには、検索キーワード「パック納入」、「販売」、「調達部手配数」のいずれかを設定してください。
            /// </summary>
            public const string W0896 = "W0896";
            /// <summary>
            /// 「処理日」には「受入日」以降の日付を指定してください。
            /// </summary>
            public const string W0897 = "W0897";
            /// <summary>
            /// [ライン／号機マスタ]に存在する「ライン／号機コード」を入力してください。
            /// </summary>
            public const string W0898 = "W0898";
            /// <summary>
            /// 「ライン／号機コード」を入力してください。
            /// </summary>
            public const string W0899 = "W0899";
            /// <summary>
            /// 「ライン／号機名」を入力してください。
            /// </summary>
            public const string W0900 = "W0900";
            /// <summary>
            /// [受注内示]または[納入計画]に存在する「登録名」を入力してください。
            /// </summary>
            public const string W0901 = "W0901";
            /// <summary>
            /// 内示ファイルの「輸出区分」が[区分明細マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0902 = "W0902";
            /// <summary>
            /// 「内示ファイル名」が全角30文字を超えています。「内示ファイル名」は全角30文字以下で入力してください。
            /// </summary>
            public const string W0903 = "W0903";
            /// <summary>
            /// Excelシートには、検索キーワード「品番」を設定してください。
            /// </summary>
            public const string W0904 = "W0904";
            /// <summary>
            /// 同一の内示情報（内示年月、納入場所、車種、識別）が明細に存在します。入力項目を確認して下さい。
            /// </summary>
            public const string W0905 = "W0905";
            /// <summary>
            /// Excelシートには、検索キーワード「登録名」を設定してください。
            /// </summary>
            public const string W0906 = "W0906";
            /// <summary>
            /// Excelシートには、検索キーワード「1」（1日）を設定してください。
            /// </summary>
            public const string W0907 = "W0907";
            /// <summary>
            /// 「ステータス」を入力してください。
            /// </summary>
            public const string W0908 = "W0908";
            /// <summary>
            /// リストに存在する「ステータス」を入力してください。
            /// </summary>
            public const string W0909 = "W0909";
            /// <summary>
            /// リストに存在する「見積依頼部門」を入力してください。
            /// </summary>
            public const string W0910 = "W0910";
            /// <summary>
            /// 「見積依頼日（開始）（終了）」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0911 = "W0911";
            /// <summary>
            /// 「見積依頼書発行日（開始）（終了）」の大小関係を正しく入力してください。
            /// </summary>
            public const string W0912 = "W0912";
            /// <summary>
            /// リストに存在する「見積拠点」を入力してください。
            /// </summary>
            public const string W0913 = "W0913";
            /// <summary>
            /// 見積依頼書発行する見積依頼の「選択」にチェックを入れてください。
            /// </summary>
            public const string W0914 = "W0914";
            /// <summary>
            /// メール送信先なしの行が選択されています。メール送信先ありの行を選択してください。
            /// </summary>
            public const string W0915 = "W0915";
            /// <summary>
            /// 図面登録ありの行が選択されています。図面登録なしの行を選択してください。
            /// </summary>
            public const string W0916 = "W0916";
            /// <summary>
            /// CSV出力する見積依頼の「選択」にチェックを入れてください。
            /// </summary>
            public const string W0917 = "W0917";
            /// <summary>
            /// 見積回答PDFをダウンロードする行を選択してください。
            /// </summary>
            public const string W0918 = "W0918";
            /// <summary>
            /// 見積回答PDFありの行を選択してください。
            /// </summary>
            public const string W0919 = "W0919";
            /// <summary>
            /// メール送信ありの行が選択されています。メール送信なしの行を選択してください。
            /// </summary>
            public const string W0920 = "W0920";
            /// <summary>
            /// 見積依頼書の発行に失敗しました。
            /// </summary>
            public const string W0921 = "W0921";
            /// <summary>
            /// 「見積拠点」を入力してください。
            /// </summary>
            public const string W0922 = "W0922";
            /// <summary>
            /// 「見積番号」を入力してください。
            /// </summary>
            public const string W0923 = "W0923";
            /// <summary>
            /// 「相手先品番」を入力してください。
            /// </summary>
            public const string W0924 = "W0924";
            /// <summary>
            /// 「相手先品名」を入力してください。
            /// </summary>
            public const string W0925 = "W0925";
            /// <summary>
            /// 「回答数量」を入力してください。
            /// </summary>
            public const string W0926 = "W0926";
            /// <summary>
            /// 「回答単位」を入力してください。
            /// </summary>
            public const string W0927 = "W0927";
            /// <summary>
            /// 「リードタイム」を入力してください。
            /// </summary>
            public const string W0928 = "W0928";
            /// <summary>
            /// 「見積有効期限」を入力してください。
            /// </summary>
            public const string W0929 = "W0929";
            /// <summary>
            /// [客先品番／車種紐付マスタ]に存在する「得意先品番」、「納入場所」を指定して下さい。
            /// </summary>
            public const string W0930 = "W0930";
            /// <summary>
            /// 「最終納入日」以降は、「納入数」の設定はできません。$CR$「最終納入日」を確認してください。
            /// </summary>
            public const string W0931 = "W0931";
            /// <summary>
            /// 「車種」「識別」が客先品番/車種紐付マスタに存在しません。客先品番/車種紐付マスタを登録してください。
            /// </summary>
            public const string W0932 = "W0932";
            /// <summary>
            /// 「ライン」が客先品番/ライン紐付マスタに存在しません。客先品番/ライン紐付マスタを登録してください。
            /// </summary>
            public const string W0933 = "W0933";
            /// <summary>
            /// 「納入場所」が顧客納入場所マスタに存在しません。顧客納入場所マスタを登録してください。
            /// </summary>
            public const string W0934 = "W0934";
            /// <summary>
            /// 「品番」には予約対象品を選択してください。
            /// </summary>
            public const string W0935 = "W0935";
            /// <summary>
            /// [区分明細マスタ]の「倉庫名」は重複しないよう入力してください。
            /// </summary>
            public const string W0936 = "W0936";
            /// <summary>
            /// [区分明細マスタ]の「台帳区分名」は重複しないよう入力してください。
            /// </summary>
            public const string W0937 = "W0937";
            /// <summary>
            /// [汎用マスタ]の「管理台帳顧客名」は重複しないよう入力してください。
            /// </summary>
            public const string W0938 = "W0938";
            /// <summary>
            /// [マスタロケーション]の「工場名」は重複しないよう入力してください。
            /// </summary>
            public const string W0939 = "W0939";
            /// <summary>
            /// [区分明細マスタ]の「識別名」は重複しないよう入力してください。
            /// </summary>
            public const string W0940 = "W0940";
            /// <summary>
            /// [区分明細マスタ]の「特殊納入場所」は重複しないよう入力してください。
            /// </summary>
            public const string W0941 = "W0941";
            /// <summary>
            /// 内示ファイルの「パナソニック品番」が[品目顧客サービスコードマスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0942 = "W0942";
            /// <summary>
            /// 内示ファイルの「パナソニック品番」が[品目マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0943 = "W0943";
            /// <summary>
            /// 画面上の２つの「PEVE品番」には同じ「PEVE品番」を入力してください。
            /// </summary>
            public const string W0944 = "W0944";
            /// <summary>
            /// 区分明細を追加後にシステム設定を行ってください。
            /// </summary>
            public const string W0945 = "W0945";
            /// <summary>
            /// 仮登録のデータは「ライン編集」を行うことはできません。
            /// </summary>
            public const string W0946 = "W0946";
            /// <summary>
            /// 同一「品番」が６明細を越えています。選択行のみ、編集画面へ表示します。
            /// </summary>
            public const string W0947 = "W0947";
            /// <summary>
            /// 「返品数量」にはゼロより大きい値を入力してください。
            /// </summary>
            public const string W0948 = "W0948";
            /// <summary>
            /// [工程完成品送り先マスタ]が存在するため、変更できません。
            /// </summary>
            public const string W0949 = "W0949";
            /// <summary>
            /// 有効開始日時点でゾーンに紐付いている予算単位を入力してください。
            /// </summary>
            public const string W0950 = "W0950";
            /// <summary>
            /// [顧客品目マスタ]に存在する「品番」を入力してください。
            /// </summary>
            public const string W0951 = "W0951";
            /// <summary>
            /// 「有効開始月」を入力してください。
            /// </summary>
            public const string W0952 = "W0952";
            /// <summary>
            /// No単位で在庫数がゼロの場合、不良数はゼロになるように入力してください。
            /// </summary>
            public const string W0953 = "W0953";
            /// <summary>
            /// 内示ファイルの「車種名」、「市輸」が[客先品番／車種紐付マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0954 = "W0954";
            /// <summary>
            /// 「最終納入日」が設定されています。$CR$「最終納入日」を確認してください。
            /// </summary>
            public const string W0955 = "W0955";
            /// <summary>
            /// 「納入場所」が「不良廃棄」の場合、「No」には前の行と同一の「No」を入力してください。
            /// </summary>
            public const string W0956 = "W0956";
            /// <summary>
            /// 当月の内示で、納入計画へ既に出力されたデータがあります。確認してください。
            /// </summary>
            public const string W0957 = "W0957";
            /// <summary>
            /// 起動中のEXCELを終了して下さい。
            /// </summary>
            public const string W0959 = "W0959";
            /// <summary>
            /// 定型（xlsまたはxlsx）のファイルを指定してください。
            /// </summary>
            public const string W0960 = "W0960";
            /// <summary>
            /// トヨタの号口の品番の場合、「HV台数一覧グループコード」を入力してください。
            /// </summary>
            public const string W0965 = "W0965";
            /// <summary>
            /// グループ代表チェック時は、「HV台数一覧グループコード」を入力してください。
            /// </summary>
            public const string W0966 = "W0966";
            /// <summary>
            /// 客先品番とPEVE品番は、どちらか一方を入力してください。
            /// </summary>
            public const string W0967 = "W0967";
            /// <summary>
            /// 内示ファイルの「パナソニック品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しません。内示ファイルを確認してください。
            /// </summary>
            public const string W0968 = "W0968";
            /// <summary>
            /// 内示ファイルの「パナソニック品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しますが、仮登録状態です。マスタを確認してください。
            /// </summary>
            public const string W0969 = "W0969";
            /// <summary>
            /// 内示ファイルの「パナソニック品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しますが、有効開始日になっていません。マスタを確認してください。
            /// </summary>
            public const string W0970 = "W0970";
            /// <summary>
            /// 内示ファイルの「得意先品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しますが、仮登録状態です。マスタを確認してください。
            /// </summary>
            public const string W0971 = "W0971";
            /// <summary>
            /// 内示ファイルの「得意先品番」、「納入場所」が[客先品番／車種紐付マスタ]に存在しますが、有効開始日になっていません。マスタを確認してください。
            /// </summary>
            public const string W0972 = "W0972";
            /// <summary>
            /// 内示ファイルの「車種名」、「市輸」が[客先品番／車種紐付マスタ]に存在しますが、仮登録状態です。マスタを確認してください。
            /// </summary>
            public const string W0973 = "W0973";
            /// <summary>
            /// 内示ファイルの「車種名」、「市輸」が[客先品番／車種紐付マスタ]に存在しますが、有効開始日になっていません。マスタを確認してください。
            /// </summary>
            public const string W0974 = "W0974";
            /// <summary>
            /// 取込対象のシートが存在しません。取込対象（A1セルが「*」でない）シートを作成してください。
            /// </summary>
            public const string W0975 = "W0975";
            /// <summary>
            /// 「生産工場」「車種」「識別」「振替時品番」は、他のシートで「有償時品番」が指定された「客先品番」として使用されているため、「振替時品番」に指定できません。
            /// </summary>
            public const string W0976 = "W0976";
            /// <summary>
            /// 「生産工場」「車種」「識別」「客先品番」は、他のシートで「振替時品番」として指定されているため「有償時品番」は指定できません。
            /// </summary>
            public const string W0977 = "W0977";
            /// <summary>
            /// 「生産工場」「車種」「識別」「振替時品番」は、「有償時品番」として使用されているため、「振替時品番」に指定できません。
            /// </summary>
            public const string W0978 = "W0978";
            /// <summary>
            /// 「生産工場」「車種」「識別」「有償時品番」は、「振替時品番」として使用されているため、「有償時品番」に指定できません。
            /// </summary>
            public const string W0979 = "W0979";
            /// <summary>
            /// 「有償時品番」入力時は、「有償時品番」の「車種」を入力してください。
            /// </summary>
            public const string W0980 = "W0980";
            /// <summary>
            /// 「振替時品番」入力時は、「振替時品番」の「車種」を入力してください。
            /// </summary>
            public const string W0981 = "W0981";
            /// <summary>
            /// 経理用収支の作成で警告が発生しました。システム管理者に問い合わせてください。
            /// </summary>
            public const string W0982 = "W0982";
            /// <summary>
            /// 補給で「生産指示区分」が「単品部品」でない場合は、「車種」を入力してください。
            /// </summary>
            public const string W0983 = "W0983";
            /// <summary>
            /// 補給で「生産指示区分」が「単品部品」でない場合は、「識別」を入力してください。
            /// </summary>
            public const string W0984 = "W0984";
            /// <summary>
            /// 補給で「生産指示区分」が「単品部品」でない場合は、「拘束数」を入力してください。
            /// </summary>
            public const string W0985 = "W0985";
            /// <summary>
            /// 更新対象のデータが見つかりません。
            /// </summary>
            public const string W1099 = "W1099";
            /// <summary>
            /// {0}対象が選択されていません。{0}を実行する明細を選択してください。
            /// </summary>
            public const string W1100 = "W1100";
            /// <summary>
            /// 「比較対象事業計画（期間）」指定時は、「比較対象事業計画（年度）」を入力してください。
            /// </summary>
            public const string W1101 = "W1101";
            /// <summary>
            /// 「{0}」は{1}バイト以内で入力してください。
            /// </summary>
            public const string W1102 = "W1102";
            /// <summary>
            /// 「{0}」が存在しません。
            /// </summary>
            public const string W1103 = "W1103";
            /// <summary>
            /// 「{0}」を入力してください。
            /// </summary>
            public const string W1104 = "W1104";
            /// <summary>
            /// 指定の予算単位の事業計画を更新する権限がありません。
            /// </summary>
            public const string W1105 = "W1105";
            /// <summary>
            /// 「{0}」に存在する年月を入力してください。
            /// </summary>
            public const string W1106 = "W1106";
            /// <summary>
            /// 「{0}」の期間の大小関係を正しく入力してください。
            /// </summary>
            public const string W1107 = "W1107";
            /// <summary>
            /// [処理予算単位マスタ]に存在する「予算単位」を入力してください。
            /// </summary>
            public const string W1108 = "W1108";
            /// <summary>
            /// [区分明細マスタ]に存在する「プロジェクト」を入力してください。
            /// </summary>
            public const string W1109 = "W1109";
            /// <summary>
            /// 稟議決裁情報が存在するため、クローズできません。
            /// </summary>
            public const string W1110 = "W1110";
            /// <summary>
            /// 最初の経理承認後は、期間の延長のみ可能です。
            /// </summary>
            public const string W1111 = "W1111";
            /// <summary>
            /// 予算外の場合は、年度をまたぐ期間の設定はできません。
            /// </summary>
            public const string W1112 = "W1112";
            /// <summary>
            /// 内経費は全体枠金額以下で入力してください。
            /// </summary>
            public const string W1113 = "W1113";
            /// <summary>
            /// 更新対象がありません。
            /// </summary>
            public const string W1114 = "W1114";
            /// <summary>
            /// {0}となるように入力してください。
            /// </summary>
            public const string W1115 = "W1115";
            /// <summary>
            /// 「部門修正中」でない固定資産は選択できません。
            /// </summary>
            public const string W1116 = "W1116";
            /// <summary>
            /// 会計連携済みの固定資産は{0}できません。
            /// </summary>
            public const string W1117 = "W1117";
            /// <summary>
            /// 選択したデータに版数が最新ではないものがあります。最新版のデータを選択してください。
            /// </summary>
            public const string W1118 = "W1118";
            /// <summary>
            /// 固定資産番号「{0}」版数「{1}」の必須項目が未設定です。固定資産メンテナンス画面で登録してください。
            /// </summary>
            public const string W1119 = "W1119";
            /// <summary>
            /// ステータスが「部門修正中」のみ削除可能です。
            /// </summary>
            public const string W1120 = "W1120";
            /// <summary>
            /// 振分登録されていますが、本当に削除してよろしいですか？
            /// </summary>
            public const string W1121 = "W1121";
            /// <summary>
            /// 会計登録済みの固定資産は経理承認解除できません。
            /// </summary>
            public const string W1122 = "W1122";
            /// <summary>
            /// 「{0}」は必須項目です。
            /// </summary>
            public const string W1123 = "W1123";
            /// <summary>
            /// 登録された「{0}」を指定してください。
            /// </summary>
            public const string W1124 = "W1124";
            /// <summary>
            /// 「{0}」は数値のみで入力してください。
            /// </summary>
            public const string W1125 = "W1125";
            /// <summary>
            /// 振分金額の合計が検収金額を超過しています。
            /// </summary>
            public const string W1126 = "W1126";
            /// <summary>
            /// アップロードデータにエラーが存在します。「エラー」ボタンをクリックしてエラー情報確認してください。
            /// </summary>
            public const string W1127 = "W1127";
            /// <summary>
            /// 「発注予算単位」には参照可能な発注予算単位を指定してください。
            /// </summary>
            public const string W1128 = "W1128";
            /// <summary>
            /// 「{0}」には日付を入力してください。
            /// </summary>
            public const string W1129 = "W1129";
            /// <summary>
            /// 「{0}」 &lt;= 「{1}」となるよう入力してください。
            /// </summary>
            public const string W1130 = "W1130";
            /// <summary>
            /// 指定された「{0}」は既に登録されています。
            /// </summary>
            public const string W1131 = "W1131";
            /// <summary>
            /// 他のユーザにより実行中です。
            /// </summary>
            public const string W1132 = "W1132";
            /// <summary>
            /// 事業計画データの中に、経理未承認のデータが存在します。経理承認後に再実行してください。
            /// </summary>
            public const string W1133 = "W1133";
            /// <summary>
            /// 周期が変更されています。前回の設定値に戻して再実行してください。
            /// </summary>
            public const string W1134 = "W1134";
            /// <summary>
            /// {0}を選択してください。
            /// </summary>
            public const string W1135 = "W1135";
            /// <summary>
            /// {0}が重複しています。
            /// </summary>
            public const string W1136 = "W1136";
            /// <summary>
            /// 版数が最終値に達しています。（固定資産番号 = {0}）
            /// </summary>
            public const string W1137 = "W1137";
            /// <summary>
            /// ファイルサイズが大きすぎます。&lt;br&gt;１メガバイト以下のファイルを指定してください。
            /// </summary>
            public const string W1138 = "W1138";
            /// <summary>
            /// {0}で更新する権限がありません。
            /// </summary>
            public const string W1139 = "W1139";
            /// <summary>
            /// {0}データがありません。{1}
            /// </summary>
            public const string W1140 = "W1140";
            /// <summary>
            /// {0}の数が不正です。正しくは{1}です。{2}
            /// </summary>
            public const string W1141 = "W1141";
            /// <summary>
            /// {0}番目の列タイトルは{1}です。{2}
            /// </summary>
            public const string W1142 = "W1142";
            /// <summary>
            /// 「部門修正中」でない固定資産の金額の更新はできません。（固定資産番号 = {0}、版数 = {1}）
            /// </summary>
            public const string W1143 = "W1143";
            /// <summary>
            /// 会計連携済みの固定資産が存在します。確認してください。（固定資産番号 = {0}、版数 = {1}）
            /// </summary>
            public const string W1145 = "W1145";
            /// <summary>
            /// 償却開始日は当月以降の日付を設定してください。（第3営業日までは前月も可能）（固定資産番号 = {0}、版数 = {1}）
            /// </summary>
            public const string W1146 = "W1146";
            /// <summary>
            /// 固定資産金額に未検収分が含まれています。確認してください。（固定資産番号 = {0}、版数 = {1}、伝票番号 = {2}）
            /// </summary>
            public const string W1147 = "W1147";
            /// <summary>
            /// 稟議決裁情報が存在するため、削除できません。
            /// </summary>
            public const string W1148 = "W1148";
            /// <summary>
            /// 「移動先場所」を入力してください。
            /// </summary>
            public const string W9001 = "W9001";
            /// <summary>
            /// 「移動先棚番号」を入力してください。
            /// </summary>
            public const string W9002 = "W9002";
            /// <summary>
            /// 「パレットNo」を入力してください。
            /// </summary>
            public const string W9003 = "W9003";
            /// <summary>
            /// 「品種」を入力してください。
            /// </summary>
            public const string W9004 = "W9004";
            /// <summary>
            /// 「積載数」を入力してください。
            /// </summary>
            public const string W9005 = "W9005";
            /// <summary>
            /// 「在庫ステータス」を入力してください。
            /// </summary>
            public const string W9006 = "W9006";
            /// <summary>
            /// 「判定日」を入力してください。
            /// </summary>
            public const string W9007 = "W9007";
            /// <summary>
            /// 「入庫先場所」を入力してください。
            /// </summary>
            public const string W9008 = "W9008";
            /// <summary>
            /// 「工場」を入力してください。
            /// </summary>
            public const string W9009 = "W9009";
            /// <summary>
            /// 「場所」を入力してください。
            /// </summary>
            public const string W9010 = "W9010";
            /// <summary>
            /// 「日付」を入力してください。
            /// </summary>
            public const string W9011 = "W9011";
            /// <summary>
            /// 「入庫先工場」を入力してください。
            /// </summary>
            public const string W9012 = "W9012";
            /// <summary>
            /// 「代表車種」を入力してください。
            /// </summary>
            public const string W9013 = "W9013";
            /// <summary>
            /// 「注液日」を入力してください。
            /// </summary>
            public const string W9014 = "W9014";
            /// <summary>
            /// 「使用可能日」を入力してください。
            /// </summary>
            public const string W9015 = "W9015";
            /// <summary>
            /// 「移動先工場」を入力してください。
            /// </summary>
            public const string W9016 = "W9016";
            /// <summary>
            /// 「生産工場」を入力してください。
            /// </summary>
            public const string W9017 = "W9017";
            /// <summary>
            /// 「生産ライン」を入力してください。
            /// </summary>
            public const string W9018 = "W9018";
            /// <summary>
            /// 存在する「生産元工場」を入力してください。
            /// </summary>
            public const string W9019 = "W9019";
            /// <summary>
            /// 存在する「生産元ライン」を入力してください。
            /// </summary>
            public const string W9020 = "W9020";
            /// <summary>
            /// 対象のパレットNoは有効期間対象外です。
            /// </summary>
            public const string W9021 = "W9021";
            /// <summary>
            /// 注液日≦判定日≦使用可能日≦使用期限となるように入力してください。
            /// </summary>
            public const string W9022 = "W9022";
            /// <summary>
            /// 積載数には1以上を入力してください。
            /// </summary>
            public const string W9023 = "W9023";
            /// <summary>
            /// 「棚番号」を入力してください。
            /// </summary>
            public const string W9024 = "W9024";
            /// <summary>
            /// 存在する「会社コード」を入力してください。
            /// </summary>
            public const string W9025 = "W9025";
            /// <summary>
            /// [マスタロケーション]に存在する「工場」を入力してください。
            /// </summary>
            public const string W9026 = "W9026";
            /// <summary>
            /// [外付けロケーションマスタ]に存在する「場所」を入力してください。
            /// </summary>
            public const string W9027 = "W9027";
            /// <summary>
            /// 存在する「場所区分」を入力してください。
            /// </summary>
            public const string W9028 = "W9028";
            /// <summary>
            /// 「場所名」を入力してください。
            /// </summary>
            public const string W9029 = "W9029";
            /// <summary>
            /// 「場所区分」を入力してください。
            /// </summary>
            public const string W9030 = "W9030";
            /// <summary>
            /// 該当するデータが存在しません。
            /// </summary>
            public const string W9031 = "W9031";
            /// <summary>
            /// 「使用期限」が過ぎています。在庫メンテナンス画面にて在庫ステータスを変更し、破棄してください。
            /// </summary>
            public const string W9032 = "W9032";
            /// <summary>
            /// 「判定日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W9033 = "W9033";
            /// <summary>
            /// 該当するデータが存在しません。呼び出し元画面に戻ります。
            /// </summary>
            public const string W9034 = "W9034";
            /// <summary>
            /// 存在する「並び順」を入力してください。
            /// </summary>
            public const string W9035 = "W9035";
            /// <summary>
            /// 画面で選択した「在庫ステータス」と同じ値のデータが存在します。
            /// </summary>
            public const string W9036 = "W9036";
            /// <summary>
            /// 未引当のため、保留解除できないデータが存在します。
            /// </summary>
            public const string W9037 = "W9037";
            /// <summary>
            /// 引当済のため、保留にできないデータが存在します。
            /// </summary>
            public const string W9038 = "W9038";
            /// <summary>
            /// 「使用期限」が過去日です。
            /// </summary>
            public const string W9039 = "W9039";
            /// <summary>
            /// 「エージング日数」を取得することができません。
            /// </summary>
            public const string W9040 = "W9040";
            /// <summary>
            /// 「注液日」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W9041 = "W9041";
            /// <summary>
            /// 存在する「代表車種」を入力してください。
            /// </summary>
            public const string W9042 = "W9042";
            /// <summary>
            /// 存在する「品種」を入力してください。
            /// </summary>
            public const string W9043 = "W9043";
            /// <summary>
            /// 存在する「エリアコード」を入力してください。
            /// </summary>
            public const string W9044 = "W9044";
            /// <summary>
            /// 存在する「拠点コード」を入力してください。
            /// </summary>
            public const string W9045 = "W9045";
            /// <summary>
            /// 存在する「在庫ステータス」を入力してください。
            /// </summary>
            public const string W9046 = "W9046";
            /// <summary>
            /// 存在する「入出庫区分」を入力してください。
            /// </summary>
            public const string W9047 = "W9047";
            /// <summary>
            /// 存在する「入出庫詳細区分」を入力してください。
            /// </summary>
            public const string W9048 = "W9048";
            /// <summary>
            /// 条件は１つ以上指定してください。
            /// </summary>
            public const string W9049 = "W9049";
            /// <summary>
            /// 存在する「移動先工場」を入力してください。
            /// </summary>
            public const string W9050 = "W9050";
            /// <summary>
            /// 存在する「移動先場所」を入力してください。
            /// </summary>
            public const string W9051 = "W9051";
            /// <summary>
            /// 「判定日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9052 = "W9052";
            /// <summary>
            /// 「注液日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9053 = "W9053";
            /// <summary>
            /// 「使用期限」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9054 = "W9054";
            /// <summary>
            /// 「使用可能日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9055 = "W9055";
            /// <summary>
            /// 「入出庫日付」を入力してください。
            /// </summary>
            public const string W9056 = "W9056";
            /// <summary>
            /// 存在する「品種記号」を入力してください。
            /// </summary>
            public const string W9057 = "W9057";
            /// <summary>
            /// 「シリアルNo」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9058 = "W9058";
            /// <summary>
            /// 構成が登録されているため、削除できません。
            /// </summary>
            public const string W9059 = "W9059";
            /// <summary>
            /// 「開始日」「終了日」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9060 = "W9060";
            /// <summary>
            /// 「勤務工場」を入力してください。
            /// </summary>
            public const string W9061 = "W9061";
            /// <summary>
            /// 存在する「勤務工場」を入力してください。
            /// </summary>
            public const string W9062 = "W9062";
            /// <summary>
            /// 入力制限バイト数を超えています。
            /// </summary>
            public const string W9063 = "W9063";
            /// <summary>
            /// 引当済のため、在庫移動できません。
            /// </summary>
            public const string W9064 = "W9064";
            /// <summary>
            /// 移動元と移動先が完全に一致している為、在庫移動できません。
            /// </summary>
            public const string W9065 = "W9065";
            /// <summary>
            /// 「個別指定」をオンにしてください。
            /// </summary>
            public const string W9066 = "W9066";
            /// <summary>
            /// 存在する「引当ステータス」を入力してください。
            /// </summary>
            public const string W9067 = "W9067";
            /// <summary>
            /// 選択できるのは１行だけです。
            /// </summary>
            public const string W9068 = "W9068";
            /// <summary>
            /// 「パック品番」を入力してください。
            /// </summary>
            public const string W9069 = "W9069";
            /// <summary>
            /// 「パック版数」を入力してください。
            /// </summary>
            public const string W9070 = "W9070";
            /// <summary>
            /// 「スタック品番」を入力してください。
            /// </summary>
            public const string W9071 = "W9071";
            /// <summary>
            /// 「スタック版数」を入力してください。
            /// </summary>
            public const string W9072 = "W9072";
            /// <summary>
            /// 「員数」の大小関係を正しく入力してください。
            /// </summary>
            public const string W9073 = "W9073";
            /// <summary>
            /// 「員数分子」を入力してください。
            /// </summary>
            public const string W9074 = "W9074";
            /// <summary>
            /// 「員数分母」を入力してください。
            /// </summary>
            public const string W9075 = "W9075";
            /// <summary>
            /// 存在する「入庫先工場」を入力してください。
            /// </summary>
            public const string W9076 = "W9076";
            /// <summary>
            /// 存在する「入庫先場所」を入力してください。
            /// </summary>
            public const string W9077 = "W9077";
            /// <summary>
            /// 存在する「棚番号」を入力してください。
            /// </summary>
            public const string W9078 = "W9078";
            /// <summary>
            /// 存在する「在庫ステータス」を入力してください。
            /// </summary>
            public const string W9079 = "W9079";
            /// <summary>
            /// 指定のパレットは入庫済です。
            /// </summary>
            public const string W9080 = "W9080";
            /// <summary>
            /// 「員数分子」には1以上の数値を入力してください。
            /// </summary>
            public const string W9081 = "W9081";
            /// <summary>
            /// 「員数分母」には1以上の数値を入力してください。
            /// </summary>
            public const string W9082 = "W9082";
            /// <summary>
            /// 「ライン」を入力してください。
            /// </summary>
            public const string W9083 = "W9083";
            /// <summary>
            /// 「積載台数」を入力してください。
            /// </summary>
            public const string W9084 = "W9084";
            /// <summary>
            /// 「モジュールＱＲ」を入力してください。
            /// </summary>
            public const string W9085 = "W9085";
            /// <summary>
            /// 存在する「ライン」を入力してください。
            /// </summary>
            public const string W9086 = "W9086";
            /// <summary>
            /// 「モジュールＱＲ」の桁数が一致しません。
            /// </summary>
            public const string W9087 = "W9087";
            /// <summary>
            /// 「モジュールＱＲ」「製造日」が数値以外です。
            /// </summary>
            public const string W9088 = "W9088";
            /// <summary>
            /// 「モジュールＱＲ」「製造月」が1～９又はX～Z以外です。
            /// </summary>
            public const string W9089 = "W9089";
            /// <summary>
            /// 「モジュールＱＲ」「製造年」がA～Z以外です。
            /// </summary>
            public const string W9090 = "W9090";
            /// <summary>
            /// 「モジュールＱＲ」「シリアルNo」が数字以外です。
            /// </summary>
            public const string W9091 = "W9091";
            /// <summary>
            /// 「モジュールＱＲ」「製造年月日」が存在しない日付です。
            /// </summary>
            public const string W9092 = "W9092";
            /// <summary>
            /// 「モジュールＱＲ」桁数が一致しません。
            /// </summary>
            public const string W9093 = "W9093";
            /// <summary>
            /// 「代表車種・ライン」の桁数が一致しません。
            /// </summary>
            public const string W9094 = "W9094";
            /// <summary>
            /// 「パレットNo」の桁数が一致しません。
            /// </summary>
            public const string W9095 = "W9095";
            /// <summary>
            /// パスワードが誤りです。
            /// </summary>
            public const string W9096 = "W9096";
            /// <summary>
            /// 存在する「車種」を入力してください。
            /// </summary>
            public const string W9097 = "W9097";
            /// <summary>
            ///  
            /// </summary>
            public const string W9098 = "W9098";
            /// <summary>
            /// 「会社コード」が設定されておりません。管理者に連絡してください。
            /// </summary>
            public const string W9099 = "W9099";
            /// <summary>
            /// 「印刷実行機区分」が設定されておりません。管理者に連絡してください。
            /// </summary>
            public const string W9100 = "W9100";
            /// <summary>
            /// 存在しない「印刷元区分」です。管理者に連絡してください。
            /// </summary>
            public const string W9101 = "W9101";
            /// <summary>
            /// 「ハンディ端末ＩＤ」が設定されておりません。管理者に連絡してください。
            /// </summary>
            public const string W9102 = "W9102";
            /// <summary>
            /// 存在する「パレットNo」を入力してください。
            /// </summary>
            public const string W9103 = "W9103";
            /// <summary>
            /// 「積載数」を入力してください。
            /// </summary>
            public const string W9104 = "W9104";
            /// <summary>
            /// 「積載数」が搭載数を超えています。
            /// </summary>
            public const string W9105 = "W9105";
            /// <summary>
            /// 存在する「パレット属性」を入力してください。
            /// </summary>
            public const string W9106 = "W9106";
            /// <summary>
            /// パレット情報が存在しません。管理者に連絡してください。
            /// </summary>
            public const string W9107 = "W9107";
            /// <summary>
            /// 使用されているハンディ端末に、出力プリンタ設定がされておりません。管理者に連絡してください。
            /// </summary>
            public const string W9108 = "W9108";
            /// <summary>
            /// 入庫可能なパレットではありません。管理者に連絡して下さい。
            /// </summary>
            public const string W9109 = "W9109";
            /// <summary>
            /// 存在する「HHT端末ID」を入力してください。
            /// </summary>
            public const string W9110 = "W9110";
            /// <summary>
            /// 存在する「印刷区分」を入力してください。
            /// </summary>
            public const string W9111 = "W9111";
            /// <summary>
            /// 「HHT端末ID」を入力してください。
            /// </summary>
            public const string W9112 = "W9112";
            /// <summary>
            /// 「印刷区分」を入力してください。
            /// </summary>
            public const string W9113 = "W9113";
            /// <summary>
            /// 「出力プリンタ名」を入力してください。
            /// </summary>
            public const string W9114 = "W9114";
            /// <summary>
            /// チェックは最大５つまでです。
            /// </summary>
            public const string W9115 = "W9115";
            /// <summary>
            /// 読み取ったQRコードが不正です。正しいQRコードを読み取ってください。
            /// </summary>
            public const string W9116 = "W9116";
            /// <summary>
            /// 読取件数が上限を超えました。登録後再度QRコードを読み取ってください。
            /// </summary>
            public const string W9117 = "W9117";
            /// <summary>
            /// QRコードを読み取ってください。
            /// </summary>
            public const string W9118 = "W9118";
            /// <summary>
            /// 「パレットNo(From)」「パレットNo(To)」の関係を正しく入力してください。
            /// </summary>
            public const string W9119 = "W9119";
            /// <summary>
            /// 存在する「管理元工場」を入力してください。
            /// </summary>
            public const string W9120 = "W9120";
            /// <summary>
            /// 「管理元工場」を入力してください。
            /// </summary>
            public const string W9121 = "W9121";
            /// <summary>
            /// 指定の「パレットNo」は出庫済です。
            /// </summary>
            public const string W9122 = "W9122";
            /// <summary>
            /// 指定の「パレットNo」は、ライン投入できません。
            /// </summary>
            public const string W9123 = "W9123";
            /// <summary>
            /// 指定の「パレットNo」は、出庫できません。
            /// </summary>
            public const string W9124 = "W9124";
            /// <summary>
            /// 指定の「棚番号」は、利用禁止中です。
            /// </summary>
            public const string W9125 = "W9125";
            /// <summary>
            /// 指定の「棚番号」は、使用可能期間を過ぎました。
            /// </summary>
            public const string W9126 = "W9126";
            /// <summary>
            /// 指定の「棚番号」は、未だ使用可能ではありません。
            /// </summary>
            public const string W9127 = "W9127";
            /// <summary>
            /// 入庫一次用の「ロケーション」が見つかりません。
            /// </summary>
            public const string W9134 = "W9134";
            /// <summary>
            /// 入庫ラベルの印刷に失敗しました。管理者に連絡してください。
            /// </summary>
            public const string W9137 = "W9137";
            /// <summary>
            /// 管理外の「パレットNo」です。管理者に連絡してください。
            /// </summary>
            public const string W9138 = "W9138";
            /// <summary>
            /// 指定の「パレットNo」は保留の為、登録できません。
            /// </summary>
            public const string W9139 = "W9139";
            /// <summary>
            /// 指定の「パレットNo」は消費の為、登録できません。
            /// </summary>
            public const string W9140 = "W9140";
            /// <summary>
            /// 移動元と移動先が一致する為、移動できません。
            /// </summary>
            public const string W9141 = "W9141";
            /// <summary>
            /// リストに存在する「入庫先工場」を入力してください。
            /// </summary>
            public const string W9143 = "W9143";
            /// <summary>
            /// リストに存在する「入庫先場所」を入力してください。
            /// </summary>
            public const string W9144 = "W9144";
            /// <summary>
            /// リストに存在する「棚番号」を入力してください。
            /// </summary>
            public const string W9145 = "W9145";
            /// <summary>
            /// リストに存在する「在庫ステータス」を入力してください。
            /// </summary>
            public const string W9146 = "W9146";
            /// <summary>
            /// リストに存在する「移動先工場」を入力してください。
            /// </summary>
            public const string W9147 = "W9147";
            /// <summary>
            /// リストに存在する「移動先場所」を入力してください。
            /// </summary>
            public const string W9148 = "W9148";
            /// <summary>
            /// リストに存在する「生産ライン」を入力してください。
            /// </summary>
            public const string W9149 = "W9149";
            /// <summary>
            /// リストに存在する「代表車種」を入力してください。
            /// </summary>
            public const string W9150 = "W9150";
            /// <summary>
            /// リストに存在する「品種」を入力してください。
            /// </summary>
            public const string W9151 = "W9151";
            /// <summary>
            /// リストに存在する「生産工場」を入力してください。
            /// </summary>
            public const string W9152 = "W9152";
            /// <summary>
            /// リストに存在する「移動先棚番号」を入力してください。
            /// </summary>
            public const string W9153 = "W9153";
            /// <summary>
            /// 入庫ラベル監視時間を超過しました。
            /// </summary>
            public const string W9154 = "W9154";
            /// <summary>
            /// 印刷できませんでした。プリンタの状態を確認してください。
            /// </summary>
            public const string W9155 = "W9155";
            /// <summary>
            /// パートナー倉庫入庫登録にエラーが発生しました。
            /// </summary>
            public const string W9156 = "W9156";
            /// <summary>
            /// パートナー倉庫出庫登録にエラーが発生しました。
            /// </summary>
            public const string W9157 = "W9157";
            /// <summary>
            /// 消費済みのパレットの為、入庫ラベルを発行できません。
            /// </summary>
            public const string W9175 = "W9175";
            /// <summary>
            /// 「計画数」を入力してください。
            /// </summary>
            public const string W9177 = "W9177";
            /// <summary>
            /// 「タクト」を入力してください。
            /// </summary>
            public const string W9178 = "W9178";
            /// <summary>
            /// 修正計画が 実績数を下回っている車種があります。
            /// </summary>
            public const string W9179 = "W9179";
            /// <summary>
            /// 指定された日付の計画は修正出来ません。参照のみとなります。
            /// </summary>
            public const string W9180 = "W9180";
            /// <summary>
            /// 仮割当パレット、または割当がない場合は割当解除できません。
            /// </summary>
            public const string W9181 = "W9181";
            /// <summary>
            /// 読込したパレットは対象便の積載予定パレットではありません。
            /// </summary>
            public const string W9185 = "W9185";
            /// <summary>
            /// 既に読込済のパレットNoです。
            /// </summary>
            public const string W9186 = "W9186";
            /// <summary>
            /// 積載できなかったパレットを便に再割当できませんでした。
            /// </summary>
            public const string W9187 = "W9187";
            /// <summary>
            /// 「便」を入力してください。
            /// </summary>
            public const string W9189 = "W9189";
            /// <summary>
            /// 存在する「便」を入力してください。
            /// </summary>
            public const string W9192 = "W9192";
            /// <summary>
            /// 「移動元」 と 「移動先」が同じです。「移動元」 または 「移動先」のどちらかを変更してください。
            /// </summary>
            public const string W9194 = "W9194";
            /// <summary>
            /// 存在する「便No」を入力してください。
            /// </summary>
            public const string W9195 = "W9195";
            /// <summary>
            /// 存在する「移動元」を入力してください。
            /// </summary>
            public const string W9196 = "W9196";
            /// <summary>
            /// 存在する「移動先」を入力してください。
            /// </summary>
            public const string W9197 = "W9197";
            /// <summary>
            /// 選択できるパレットが見つかりませんでした。
            /// </summary>
            public const string W9216 = "W9216";
            /// <summary>
            /// 「代表車種」 または 「品番」のどちらかを入力してください。
            /// </summary>
            public const string W9217 = "W9217";
            /// <summary>
            /// 常温棚から出庫できる在庫がありません。
            /// </summary>
            public const string W9218 = "W9218";
            /// <summary>
            /// 存在する「ライングループ」を入力してください。
            /// </summary>
            public const string W9219 = "W9219";
            /// <summary>
            /// 警告終了しました。
            /// </summary>
            public const string W9220 = "W9220";
            /// <summary>
            /// 「ライングループ」を入力してください。
            /// </summary>
            public const string W9224 = "W9224";
            /// <summary>
            /// 選択したパレットの情報が変更されています。パレットを再選択してください。
            /// </summary>
            public const string W9230 = "W9230";
            /// <summary>
            /// 対象座席の割当が変更されています。座席の割当を確認してください。
            /// </summary>
            public const string W9231 = "W9231";
            /// <summary>
            /// 変更後のパレットが未選択です。
            /// </summary>
            public const string W9232 = "W9232";
            /// <summary>
            ///  「依頼元ライン」を入力してください。
            /// </summary>
            public const string W9233 = "W9233";
            /// <summary>
            /// 存在する「依頼元ライン」を入力してください。
            /// </summary>
            public const string W9234 = "W9234";
            /// <summary>
            /// 「日付」には、1800/1/1～2099/12/31までの日付を指定してください。
            /// </summary>
            public const string W9235 = "W9235";
            /// <summary>
            /// 「対象年月」には、1800/1～2099/12までの日付を指定してください。
            /// </summary>
            public const string W9239 = "W9239";
            /// <summary>
            /// 依頼書が未発行なので、再発行できません。
            /// </summary>
            public const string W9240 = "W9240";
            /// <summary>
            /// 選択されたラインには入出庫ルートが定義されていません。
            /// </summary>
            public const string W9242 = "W9242";
            /// <summary>
            /// 指定日の便割当情報がありません。
            /// </summary>
            public const string W9249 = "W9249";
            /// <summary>
            /// 読込したパレットは依頼書に記載されたパレットではありません。
            /// </summary>
            public const string W9250 = "W9250";
            /// <summary>
            /// 入庫先が正しくありません。
            /// </summary>
            public const string W9251 = "W9251";
            /// <summary>
            /// 読込したパレットは出庫対象のパレットではありません。
            /// </summary>
            public const string W9252 = "W9252";
            /// <summary>
            /// 開始月が、当月・翌月以外です。 
            /// </summary>
            public const string W9253 = "W9253";
            /// <summary>
            /// 終了月が、当月～翌々月以外です。
            /// </summary>
            public const string W9254 = "W9254";
            /// <summary>
            /// 選択された品番には入庫ルートが設定されていません。
            /// </summary>
            public const string W9255 = "W9255";
       
            #endregion

            #region "確認メッセージ (Q)"

            /// <summary>
            /// 編集中のデータが存在します。破棄してもよろしいですか？
            /// </summary>
            public const string Q0003 = "Q0003";
            /// <summary>
            /// 納入便マスタを削除しますか？
            /// </summary>
            public const string Q0004 = "Q0004";
            /// <summary>
            /// 削除します。よろしいですか？
            /// </summary>
            public const string Q0005 = "Q0005";
            /// <summary>
            /// メニュー画面を終了してよろしいですか？
            /// </summary>
            public const string Q0006 = "Q0006";
            /// <summary>
            /// MRPを起動します。よろしいですか？
            /// </summary>
            public const string Q0007 = "Q0007";
            /// <summary>
            /// 発注確定します。よろしいですか？
            /// </summary>
            public const string Q0008 = "Q0008";
            /// <summary>
            /// 生産計画を登録します。よろしいですか？
            /// </summary>
            public const string Q0009 = "Q0009";
            /// <summary>
            /// 未処理のHHT受入データが存在します。終了してもよろしいですか？
            /// </summary>
            public const string Q0010 = "Q0010";
            /// <summary>
            /// 未処理のHHT出庫データが存在します。終了してもよろしいですか？
            /// </summary>
            public const string Q0011 = "Q0011";
            /// <summary>
            /// 出庫するデータが１件もありません。よろしいですか？
            /// </summary>
            public const string Q0012 = "Q0012";
            /// <summary>
            /// 受入ロケーションが納入予定場所と違います。受入ロケーションを変更してもよろしいですか？
            /// </summary>
            public const string Q0013 = "Q0013";
            /// <summary>
            /// 便の「数量」が発注ロットの倍数で入力されていません。この数量で変更してもよろしいですか？
            /// </summary>
            public const string Q0014 = "Q0014";
            /// <summary>
            /// 単価未決の注文／受入履歴に単価を反映します。よろしいですか？
            /// </summary>
            public const string Q0015 = "Q0015";
            /// <summary>
            /// 「数量」が発注ロットの倍数で入力されていません。この数量でよろしいですか？
            /// </summary>
            public const string Q0016 = "Q0016";
            /// <summary>
            /// 受入するデータが１件もありません。よろしいですか？
            /// </summary>
            public const string Q0017 = "Q0017";
            /// <summary>
            /// 取消処理を行います。よろしいですか？
            /// </summary>
            public const string Q0018 = "Q0018";
            /// <summary>
            /// 原価繰越を起動します。よろしいですか？
            /// </summary>
            public const string Q0019 = "Q0019";
            /// <summary>
            /// [宛先グループマスタ]を削除します。よろしいですか？
            /// </summary>
            public const string Q0020 = "Q0020";
            /// <summary>
            /// HHTより受信した棚卸データファイルを削除します。よろしいですか？
            /// </summary>
            public const string Q0021 = "Q0021";
            /// <summary>
            /// [宛先グループマスタ]および当該宛先グループを使用している[帳票個別宛先マスタ]を削除します。よろしいですか？
            /// </summary>
            public const string Q0022 = "Q0022";
            /// <summary>
            /// 前日以前の「納期」が指定されています。よろしいですか？
            /// </summary>
            public const string Q0023 = "Q0023";
            /// <summary>
            /// 下請法対象の仕入先です。「納期」「数量」の変更を行いますか？
            /// </summary>
            public const string Q0024 = "Q0024";
            /// <summary>
            /// 「変更後CPO」が発注ロットの倍数で入力されていません。この数量でよろしいですか？
            /// </summary>
            public const string Q0025 = "Q0025";
            /// <summary>
            /// 3ヶ月以上先への納期変更となりますがよろしいですか？
            /// </summary>
            public const string Q0026 = "Q0026";
            /// <summary>
            /// 原材料在庫一覧表の本締め処理を実行します。よろしいですか？
            /// </summary>
            public const string Q0027 = "Q0027";
            /// <summary>
            /// 顧客サービスコード及び、関連する販売価格、ASC連絡情報を削除します。よろしいですか？
            /// </summary>
            public const string Q0028 = "Q0028";
            /// <summary>
            /// 起動中のEXCELを終了して下さい。ダウンロードを実行してよろしいですか？
            /// </summary>
            public const string Q0029 = "Q0029";
            /// <summary>
            /// 品番からファイル名を生成しようとしましたが、$CR$ファイル名に使えない文字が含まれています。$CR$全角文字に置き換えてよろしいですか？
            /// </summary>
            public const string Q0030 = "Q0030";
            /// <summary>
            /// 代表ラインが既に存在します。代表ラインを変更しますか？
            /// </summary>
            public const string Q0031 = "Q0031";
            /// <summary>
            /// 予約発注を登録します。よろしいですか？
            /// </summary>
            public const string Q0032 = "Q0032";
            /// <summary>
            /// 予約発注を変更します。よろしいですか？
            /// </summary>
            public const string Q0033 = "Q0033";
            /// <summary>
            /// 予約発注を削除します。よろしいですか？
            /// </summary>
            public const string Q0034 = "Q0034";
            /// <summary>
            /// [区分明細マスタ]が登録済です。削除してもよろしいですか？
            /// </summary>
            public const string Q0035 = "Q0035";
            /// <summary>
            /// 管理台帳を取込ます。よろしいですか？
            /// </summary>
            public const string Q0036 = "Q0036";
            /// <summary>
            /// {0}月度　承認処理を実行します。よろしいですか？
            /// </summary>
            public const string Q0037 = "Q0037";
            /// <summary>
            /// {0}月度　取消処理を実行します。よろしいですか？
            /// </summary>
            public const string Q0038 = "Q0038";
            /// <summary>
            /// 調達費内訳ダウンロードを実行します。よろしいですか？
            /// </summary>
            public const string Q0039 = "Q0039";
            /// <summary>
            /// 調達費内訳アップロードを実行します。よろしいですか？
            /// </summary>
            public const string Q0040 = "Q0040";
            /// <summary>
            /// 「最終納入日」が設定されている為、最終納入日以降は日割されません。よろしいですか？
            /// </summary>
            public const string Q0041 = "Q0041";
            /// <summary>
            /// 同一の納入計画登録名の中に、車種、識別、納入場所が重複するデータが存在します。よろしいですか？
            /// </summary>
            public const string Q0042 = "Q0042";
            /// <summary>
            /// グループ代表が存在しません。よろしいですか？
            /// </summary>
            public const string Q0043 = "Q0043";
            /// <summary>
            /// グループ代表が既に存在します。よろしいですか？
            /// </summary>
            public const string Q0044 = "Q0044";
            /// <summary>
            /// グループ代表です。削除してもよろしいですか？
            /// </summary>
            public const string Q0045 = "Q0045";
            /// <summary>
            /// 「最終納入日」以降に「納入数」が入力されています。よろしいですか？
            /// </summary>
            public const string Q0046 = "Q0046";
            /// <summary>
            /// 仕入内訳明細ダウンロードを実行します。よろしいですか？
            /// </summary>
            public const string Q0047 = "Q0047";
            /// <summary>
            /// 棚卸が確定されてません。承認処理を実施してよろしいですか？
            /// </summary>
            public const string Q0048 = "Q0048";
            /// <summary>
            /// 納入数が収容数の倍数になっていない日があります。よろしいですか？
            /// </summary>
            public const string Q0049 = "Q0049";
            /// <summary>
            /// 見積依頼書を発行します。よろしいですか？
            /// </summary>
            public const string Q0050 = "Q0050";
            /// <summary>
            /// 見積依頼CSVを出力します。よろしいですか？
            /// </summary>
            public const string Q0051 = "Q0051";
            /// <summary>
            /// 見積回答を登録します。よろしいですか？
            /// </summary>
            public const string Q0052 = "Q0052";
            /// <summary>
            /// 見積回答PDFをダウンロードします。よろしいですか？
            /// </summary>
            public const string Q0053 = "Q0053";
            /// <summary>
            /// 予算単位が他のゾーンと重複しています。$CR$反映してもよろしいですか？
            /// </summary>
            public const string Q0054 = "Q0054";
            /// <summary>
            /// 原価連携仕掛品収支の原価連携・会計連携がされています。よろしいですか？
            /// </summary>
            public const string Q0056 = "Q0056";
            /// <summary>
            /// 原価連携材料収支の原価連携・会計連携がされています。よろしいですか？
            /// </summary>
            public const string Q0057 = "Q0057";
            /// <summary>
            /// {0}月度　仮締め処理を実行します。よろしいですか？
            /// </summary>
            public const string Q0059 = "Q0059";
            /// <summary>
            /// 作業日報の反映が完了していません。$CR$仮締め処理を実行してよろしいですか？
            /// </summary>
            public const string Q0060 = "Q0060";
            /// <summary>
            /// {0}$CR$の製造承認を解除します。よろしいですか？
            /// </summary>
            public const string Q0068 = "Q0068";
            /// <summary>
            /// 製造未承認「×」または 製造承認済(収支変更あり)「●」の予算単位があります。$CR$承認処理を実行してもよろしいですか？
            /// </summary>
            public const string Q0069 = "Q0069";
            /// <summary>
            /// 選択された明細の{0}を実行します。よろしいですか？
            /// </summary>
            public const string Q0071 = "Q0071";
            /// <summary>
            /// {0}を実行します。よろしいですか？
            /// </summary>
            public const string Q0072 = "Q0072";
            /// <summary>
            /// 版数が最大でない固定資産も選択されていますが、よろしいですか？
            /// </summary>
            public const string Q0073 = "Q0073";
            /// <summary>
            /// 経理連携用ファイルが出力済の固定資産がありますが、よろしいですか？
            /// </summary>
            public const string Q0074 = "Q0074";
            /// <summary>
            /// 固定資産設定情報をアップロードします。よろしいですか？
            /// </summary>
            public const string Q0075 = "Q0075";
            /// <summary>
            /// 周期の変更は次回の年度繰越まで行えませんが、今の設定でよろしいですか？
            /// </summary>
            public const string Q0076 = "Q0076";
            /// <summary>
            /// 計画金額が初期表示時の金額に戻りますが、よろしいですか？
            /// </summary>
            public const string Q0077 = "Q0077";
            /// <summary>
            /// 登録します。よろしいですか？
            /// </summary>
            public const string Q9001 = "Q9001";
            /// <summary>
            /// 追加します。よろしいですか？
            /// </summary>
            public const string Q9002 = "Q9002";
            /// <summary>
            /// 変更します。よろしいですか？
            /// </summary>
            public const string Q9003 = "Q9003";
            /// <summary>
            /// メニュー画面に遷移します。よろしいですか？
            /// </summary>
            public const string Q9004 = "Q9004";
            /// <summary>
            /// 在庫が消費扱いになる為、在庫情報の変更はできません。$CR$変更情報を取消し、初期表示状態に戻します。よろしいですか？
            /// </summary>
            public const string Q9007 = "Q9007";
            /// <summary>
            /// 前の画面に戻りますか？
            /// </summary>
            public const string Q9008 = "Q9008";
            /// <summary>
            /// 便の割当を変更します。よろしいですか？
            /// </summary>
            public const string Q9011 = "Q9011";
            /// <summary>
            /// 便の割当を解除します。よろしいですか？
            /// </summary>
            public const string Q9012 = "Q9012";
            /// <summary>
            /// パレットを選択せずに終了します。よろしいですか？
            /// </summary>
            public const string Q9014 = "Q9014";
            /// <summary>
            /// 当初計画に設定されている車種で、合計数が一致しない車種が存在します。登録を続けますか？
            /// </summary>
            public const string Q9016 = "Q9016";
            /// <summary>
            /// Cゾーン出庫指示板に表示しているパレットの割当を変更します。よろしいですか？
            /// </summary>
            public const string Q9018 = "Q9018";
            /// <summary>
            /// 依頼書を印刷せずに前の画面に戻ります。よろしいですか？
            /// </summary>
            public const string Q9020 = "Q9020";
            /// <summary>
            /// 指示数と読込数が異なります。$CR$読込パレットNoで依頼書を発行してもよろしいですか？
            /// </summary>
            public const string Q9021 = "Q9021";

            #endregion

            #region "エラーメッセージ (E)"
            /// <summary>
            /// 異常終了しました。
            /// </summary>
            public const string E0001 = "E0001";
            /// <summary>
            /// 会社コードが[会社コード]に見つかりません。
            /// </summary>
            public const string E0002 = "E0002";
            /// <summary>
            /// マスタLOCが[マスタLOC]に見つかりません。
            /// </summary>
            public const string E0003 = "E0003";
            /// <summary>
            /// 品番が[品目マスタ]に見つかりません。
            /// </summary>
            public const string E0004 = "E0004";
            /// <summary>
            /// 品番が[品目カタログ]に見つかりません。
            /// </summary>
            public const string E0005 = "E0005";
            /// <summary>
            /// 削除品番は処理できません。
            /// </summary>
            public const string E0006 = "E0006";
            /// <summary>
            /// ワークセンターロケーションが設定されていません。
            /// </summary>
            public const string E0008 = "E0008";
            /// <summary>
            /// [繰返計画]は電子カンバン結合されているので、[繰返計画スケジュール]計画数を減らすことはできません。
            /// </summary>
            public const string E0009 = "E0009";
            /// <summary>
            /// [繰返計画]は電子カンバン結合されているので、[繰返計画スケジュール]は削除できません。
            /// </summary>
            public const string E0010 = "E0010";
            /// <summary>
            /// [繰返計画スケジュール]完了数が設定されている[繰返計画スケジュール]は削除できません。
            /// </summary>
            public const string E0011 = "E0011";
            /// <summary>
            /// [繰返計画スケジュール]計画数を[繰返計画スケジュール]完了数未満にすることはできません。
            /// </summary>
            public const string E0012 = "E0012";
            /// <summary>
            /// [繰返計画工順]の複写元の[工順]と[繰返計画部品表]の複写元の[部品表]がありません。
            /// </summary>
            public const string E0013 = "E0013";
            /// <summary>
            /// [繰返計画工順]の複写元の[工順]がありません。
            /// </summary>
            public const string E0014 = "E0014";
            /// <summary>
            /// [繰返計画部品表]の複写元の[部品表]がありません。
            /// </summary>
            public const string E0015 = "E0015";
            /// <summary>
            /// [繰返計画保守ヘッダTK I/F]工順使用フラグの値が"I"でも"N"でもありません。
            /// </summary>
            public const string E0016 = "E0016";
            /// <summary>
            /// [繰返計画保守ヘッダTK I/F]部品表使用フラグの値が"I"でも"N"でもありません。
            /// </summary>
            public const string E0017 = "E0017";
            /// <summary>
            /// [繰返計画]はすでに製造締済です。
            /// </summary>
            public const string E0018 = "E0018";
            /// <summary>
            /// [繰返計画]の追加または変更に失敗しました。
            /// </summary>
            public const string E0019 = "E0019";
            /// <summary>
            /// [繰返計画スケジュール]の追加、変更、または削除に失敗しました。
            /// </summary>
            public const string E0020 = "E0020";
            /// <summary>
            /// ロケーションが[ロケーション]に見つかりません。
            /// </summary>
            public const string E0021 = "E0021";
            /// <summary>
            /// ロケーションのロケーションタイプが"WC"でありません。
            /// </summary>
            public const string E0022 = "E0022";
            /// <summary>
            /// 会社コードのセキュリティエラーです。
            /// </summary>
            public const string E0023 = "E0023";
            /// <summary>
            /// マスタLOCのセキュリティエラーです。
            /// </summary>
            public const string E0024 = "E0024";
            /// <summary>
            /// [繰返計画保守明細TK I/F]計画元予算単位が[予算単位]に見つかりません。
            /// </summary>
            public const string E0025 = "E0025";
            /// <summary>
            /// [会社コード]購買会社コードが設定されていません。
            /// </summary>
            public const string E0026 = "E0026";
            /// <summary>
            /// 会社コードが[購買会社コード]に見つかりません。
            /// </summary>
            public const string E0027 = "E0027";
            /// <summary>
            /// MRPサイクルが[MRPサイクル]に見つかりません。
            /// </summary>
            public const string E0028 = "E0028";
            /// <summary>
            /// マスタLOCが[MRPロケーション]に見つかりません。
            /// </summary>
            public const string E0029 = "E0029";
            /// <summary>
            /// MRP処理が実行中です。
            /// </summary>
            public const string E0030 = "E0030";
            /// <summary>
            /// MPS処理が実行中です。
            /// </summary>
            public const string E0031 = "E0031";
            /// <summary>
            /// MRP処理でエラーが発生しています。
            /// </summary>
            public const string E0032 = "E0032";
            /// <summary>
            /// MPS処理でエラーが発生しています。
            /// </summary>
            public const string E0033 = "E0033";
            /// <summary>
            /// [品目マスタ]A/C区分が設定されていません。
            /// </summary>
            public const string E0034 = "E0034";
            /// <summary>
            /// 会社コードが[買掛ロケーション]に見つかりません。
            /// </summary>
            public const string E0035 = "E0035";
            /// <summary>
            /// 調達担当が[調達担当者]に見つかりません。
            /// </summary>
            public const string E0036 = "E0036";
            /// <summary>
            /// コンフィグレーション品番は指定できません。
            /// </summary>
            public const string E0037 = "E0037";
            /// <summary>
            /// CPOは既に変換済です
            /// </summary>
            public const string E0038 = "E0038";
            /// <summary>
            /// 削除フラグが立っている品番は指定できません。
            /// </summary>
            public const string E0039 = "E0039";
            /// <summary>
            /// [品目マスタ]調達担当が設定されていません。
            /// </summary>
            public const string E0040 = "E0040";
            /// <summary>
            /// 品目単価が設定されていません。
            /// </summary>
            public const string E0041 = "E0041";
            /// <summary>
            /// 通貨の変換レートが設定されていません。
            /// </summary>
            public const string E0042 = "E0042";
            /// <summary>
            /// 検査区分が設定されていません。
            /// </summary>
            public const string E0043 = "E0043";
            /// <summary>
            /// 削除購買ロケーションは指定できません。
            /// </summary>
            public const string E0044 = "E0044";
            /// <summary>
            /// 保留購買ロケーションは指定できません。
            /// </summary>
            public const string E0045 = "E0045";
            /// <summary>
            /// 品番の仕入先単価の使用通貨が異なっています。
            /// </summary>
            public const string E0046 = "E0046";
            /// <summary>
            /// 単位変換が定義されていません。
            /// </summary>
            public const string E0047 = "E0047";
            /// <summary>
            /// 削除買掛ロケーションは指定できません。
            /// </summary>
            public const string E0048 = "E0048";
            /// <summary>
            /// [品目マスタ]または[マスタLOC別品目マスタ]に仕入先が設定されていません。
            /// </summary>
            public const string E0049 = "E0049";
            /// <summary>
            /// 削除仕入先ロケーションは指定できません。
            /// </summary>
            public const string E0050 = "E0050";
            /// <summary>
            /// 仕入先ロケーションが[仕入先ロケーション]に見つかりません。
            /// </summary>
            public const string E0051 = "E0051";
            /// <summary>
            /// 予算単位が[予算単位マスタ]に見つかりません。
            /// </summary>
            public const string E0052 = "E0052";
            /// <summary>
            /// 品番が[外付品目マスタ]に見つかりません。
            /// </summary>
            public const string E0053 = "E0053";
            /// <summary>
            /// 仕入先ロケーションが[仕入先購買]に見つかりません。
            /// </summary>
            public const string E0054 = "E0054";
            /// <summary>
            /// プログレスエンジニアリング品番は指定できません。
            /// </summary>
            public const string E0055 = "E0055";
            /// <summary>
            /// [個別発注ワーク]の登録でエラーが発生しました。
            /// </summary>
            public const string E0056 = "E0056";
            /// <summary>
            /// 個別発注登録処理でエラーが発生しました。
            /// </summary>
            public const string E0057 = "E0057";
            /// <summary>
            /// 間材用の稼働日WCが設定されていません。
            /// </summary>
            public const string E0058 = "E0058";
            /// <summary>
            /// 購買オーダ番号の採番に失敗しました。
            /// </summary>
            public const string E0059 = "E0059";
            /// <summary>
            /// 購買オーダの作成に失敗しました。
            /// </summary>
            public const string E0060 = "E0060";
            /// <summary>
            /// [外付購買オーダ納入便情報]の追加処理が上位レコードと同期していません。
            /// </summary>
            public const string E0061 = "E0061";
            /// <summary>
            /// 使用区分が発注停止の品番は指定できません。
            /// </summary>
            public const string E0062 = "E0062";
            /// <summary>
            /// サービスの不正な呼び出しが行われました。アプリケーションを停止します。再度、アプリケーションを起動しなおして下さい。
            /// </summary>
            public const string E0063 = "E0063";
            /// <summary>
            /// [品目マスタメンテデータ]の登録でエラーが発生しました。
            /// </summary>
            public const string E0064 = "E0064";
            /// <summary>
            /// Shellの起動に失敗しました。
            /// </summary>
            public const string E0065 = "E0065";
            /// <summary>
            /// [材料受入、出庫、移動TKIF]の登録でエラーが発生しました。
            /// </summary>
            public const string E0066 = "E0066";
            /// <summary>
            /// 購入実績入力処理でエラーが発生しました。
            /// </summary>
            public const string E0067 = "E0067";
            /// <summary>
            /// 補給需要登録処理でエラーが発生しました。
            /// </summary>
            public const string E0068 = "E0068";
            /// <summary>
            /// 注文変更処理でエラーが発生しました。
            /// </summary>
            public const string E0069 = "E0069";
            /// <summary>
            /// 受入日が有効期間外です。
            /// </summary>
            public const string E0070 = "E0070";
            /// <summary>
            /// 処理日が有効期間外です。
            /// </summary>
            public const string E0071 = "E0071";
            /// <summary>
            /// 購買オーダの受入に失敗しました。
            /// </summary>
            public const string E0072 = "E0072";
            /// <summary>
            /// 購買オーダが[購買オーダヘッダ]に見つかりません。
            /// </summary>
            public const string E0073 = "E0073";
            /// <summary>
            /// 購買オーダが[購買オーダ明細]に見つかりません。
            /// </summary>
            public const string E0074 = "E0074";
            /// <summary>
            /// 購買オーダの受入数がオーダ数を超えています。
            /// </summary>
            public const string E0075 = "E0075";
            /// <summary>
            /// 購買オーダが[購買オーダ納入明細]に見つかりません。
            /// </summary>
            public const string E0076 = "E0076";
            /// <summary>
            /// 購買オーダが[外付購買オーダ付加情報]に見つかりません。
            /// </summary>
            public const string E0077 = "E0077";
            /// <summary>
            /// 購買オーダが[外付購買オーダ納入便情報]に見つかりません。
            /// </summary>
            public const string E0078 = "E0078";
            /// <summary>
            /// 委託ロケーションはこの業務で使用できません。
            /// </summary>
            public const string E0079 = "E0079";
            /// <summary>
            /// 棚管理されているロケーションの棚が指定されていません。
            /// </summary>
            public const string E0080 = "E0080";
            /// <summary>
            /// 棚が[棚]に見つかりません。
            /// </summary>
            public const string E0081 = "E0081";
            /// <summary>
            /// 棚が保留中なので、この業務で使用できません。
            /// </summary>
            public const string E0082 = "E0082";
            /// <summary>
            /// 受入公差が[受入公差]に見つかりません。
            /// </summary>
            public const string E0083 = "E0083";
            /// <summary>
            /// 購買オーダの受入数が受入公差を超えています。
            /// </summary>
            public const string E0084 = "E0084";
            /// <summary>
            /// 受入番号の採番に失敗しました。
            /// </summary>
            public const string E0085 = "E0085";
            /// <summary>
            /// [入庫、出庫、移動TKIF]処理種別が処理対象外です。
            /// </summary>
            public const string E0086 = "E0086";
            /// <summary>
            /// 品番が在庫管理品ではありません。
            /// </summary>
            public const string E0087 = "E0087";
            /// <summary>
            /// 品番が[品目原価]に見つかりません。
            /// </summary>
            public const string E0088 = "E0088";
            /// <summary>
            /// 品番が[品目原価詳細]に見つかりません。
            /// </summary>
            public const string E0089 = "E0089";
            /// <summary>
            /// 品番が[品目自動車その他]に見つかりません。
            /// </summary>
            public const string E0090 = "E0090";
            /// <summary>
            /// 品番が[品目A/C区分]に見つかりません。
            /// </summary>
            public const string E0091 = "E0091";
            /// <summary>
            /// 理由コードが[理由コード]に見つかりません。
            /// </summary>
            public const string E0092 = "E0092";
            /// <summary>
            /// 移動チケット番号の採番に失敗しました。
            /// </summary>
            public const string E0093 = "E0093";
            /// <summary>
            /// 材料受入に失敗しました。
            /// </summary>
            public const string E0094 = "E0094";
            /// <summary>
            /// 在庫がありません。
            /// </summary>
            public const string E0095 = "E0095";
            /// <summary>
            /// 在庫が足りません。
            /// </summary>
            public const string E0096 = "E0096";
            /// <summary>
            /// 材料出庫に失敗しました。
            /// </summary>
            public const string E0097 = "E0097";
            /// <summary>
            /// 移動先のマスタLOCが[マスタLOC]に見つかりません。
            /// </summary>
            public const string E0098 = "E0098";
            /// <summary>
            /// 移動先のマスタLOCのセキュリティエラーです。
            /// </summary>
            public const string E0099 = "E0099";
            /// <summary>
            /// 移動先の予算単位が[予算単位]に見つかりません。
            /// </summary>
            public const string E0100 = "E0100";
            /// <summary>
            /// 移動先のロケーションが[ロケーション]に見つかりません。
            /// </summary>
            public const string E0101 = "E0101";
            /// <summary>
            /// 移動元のロケーション・棚と移動先のロケーション・棚が同じです。
            /// </summary>
            public const string E0102 = "E0102";
            /// <summary>
            /// 移動先の棚管理されているロケーションの棚が指定されていません。
            /// </summary>
            public const string E0103 = "E0103";
            /// <summary>
            /// 移動先の棚が[棚]に見つかりません。
            /// </summary>
            public const string E0104 = "E0104";
            /// <summary>
            /// 移動先の棚が保留中なので、この業務で使用できません。
            /// </summary>
            public const string E0105 = "E0105";
            /// <summary>
            /// マスタLOC間在庫移動に失敗しました。
            /// </summary>
            public const string E0106 = "E0106";
            /// <summary>
            /// 出庫明細番号の採番に失敗しました。
            /// </summary>
            public const string E0107 = "E0107";
            /// <summary>
            /// 会社コードが[会社コード追加情報]に見つかりません。
            /// </summary>
            public const string E0108 = "E0108";
            /// <summary>
            /// 品番が[品目PRP A/C区分]に見つかりません。
            /// </summary>
            public const string E0109 = "E0109";
            /// <summary>
            /// 購買オーダのクローズに失敗しました。
            /// </summary>
            public const string E0110 = "E0110";
            /// <summary>
            /// 購買オーダの変更に失敗しました。
            /// </summary>
            public const string E0111 = "E0111";
            /// <summary>
            /// 購買オーダは既にクローズされているので、変更できません。
            /// </summary>
            public const string E0112 = "E0112";
            /// <summary>
            /// 購買オーダのオーダ数を受入数未満に変更することはできません。
            /// </summary>
            public const string E0113 = "E0113";
            /// <summary>
            /// 注文書印刷情報が[注文書印刷情報]に見つかりません。
            /// </summary>
            public const string E0114 = "E0114";
            /// <summary>
            /// 納品書印刷情報が[納品書印刷情報]に見つかりません。
            /// </summary>
            public const string E0115 = "E0115";
            /// <summary>
            /// ロケーション間移動に失敗しました。
            /// </summary>
            public const string E0116 = "E0116";
            /// <summary>
            /// 購買オーダは既にクローズされているので、受入できません。
            /// </summary>
            public const string E0117 = "E0117";
            /// <summary>
            /// 会社コードが[会社コード処理グループ]に見つかりません。
            /// </summary>
            public const string E0118 = "E0118";
            /// <summary>
            /// ロケーションが指定されていません。
            /// </summary>
            public const string E0119 = "E0119";
            /// <summary>
            /// 伝票番号の採番に失敗しました。
            /// </summary>
            public const string E0120 = "E0120";
            /// <summary>
            /// [INPUTパラメータ]プロセスIDが設定されていません。
            /// </summary>
            public const string E0121 = "E0121";
            /// <summary>
            /// [INPUTパラメータ]会社コードが設定されていません。
            /// </summary>
            public const string E0122 = "E0122";
            /// <summary>
            /// [マスタLOC別品目マスタ]に間材の納入ロケーション・棚が未設定です。
            /// </summary>
            public const string E0123 = "E0123";
            /// <summary>
            /// [peve受入履歴]の追加に失敗しました。
            /// </summary>
            public const string E0124 = "E0124";
            /// <summary>
            /// [peve入出庫履歴]の追加に失敗しました。
            /// </summary>
            public const string E0125 = "E0125";
            /// <summary>
            /// [実数管理品]の追加に失敗しました。
            /// </summary>
            public const string E0126 = "E0126";
            /// <summary>
            /// ロットNoが[実数管理品]に見つかりません。
            /// </summary>
            public const string E0127 = "E0127";
            /// <summary>
            /// ロットNoは既に出庫されています。
            /// </summary>
            public const string E0128 = "E0128";
            /// <summary>
            /// ロットNoの採番に失敗しました。
            /// </summary>
            public const string E0129 = "E0129";
            /// <summary>
            /// [BB材料受入ヘッダ]の追加に失敗しました。
            /// </summary>
            public const string E0130 = "E0130";
            /// <summary>
            /// [BB材料出庫ヘッダ]の追加に失敗しました。
            /// </summary>
            public const string E0131 = "E0131";
            /// <summary>
            /// [BB材料出庫明細]の追加に失敗しました。
            /// </summary>
            public const string E0132 = "E0132";
            /// <summary>
            /// [SFDC ML間在庫移動I/F]の追加に失敗しました。
            /// </summary>
            public const string E0133 = "E0133";
            /// <summary>
            /// [SFDC購買オーダ受入I/F]の追加に失敗しました。
            /// </summary>
            public const string E0134 = "E0134";
            /// <summary>
            /// ファイル転送が処理中のため、ファイル転送を実行できません。$CR$転送の完了を待つか、エラーがある場合は管理者に連絡して下さい。
            /// </summary>
            public const string E0135 = "E0135";
            /// <summary>
            /// HHT取込データのフォーマットが正しくありません
            /// </summary>
            public const string E0136 = "E0136";
            /// <summary>
            /// 購買オーダ情報が取得できませんでした。
            /// </summary>
            public const string E0137 = "E0137";
            /// <summary>
            /// 受入処理でエラーが発生しました。
            /// </summary>
            public const string E0138 = "E0138";
            /// <summary>
            /// 受入ファイルの保存に失敗しました。
            /// </summary>
            public const string E0139 = "E0139";
            /// <summary>
            /// HHT通信処理でエラーが発生しました。HHTの接続を確認して再度実行してください。
            /// </summary>
            public const string E0140 = "E0140";
            /// <summary>
            /// HHT通信中にタイムアウトしました。HHTデータ取込処理を再度実行してください。
            /// </summary>
            public const string E0141 = "E0141";
            /// <summary>
            /// 材料振替処理でエラーが発生しました。
            /// </summary>
            public const string E0142 = "E0142";
            /// <summary>
            /// 注文書印刷前処理でエラーが発生しました。
            /// </summary>
            public const string E0143 = "E0143";
            /// <summary>
            /// 顧客支給品単価決定処理でエラーが発生しました。
            /// </summary>
            public const string E0144 = "E0144";
            /// <summary>
            /// [INPUTパラメータ]支給年月が設定されていません。
            /// </summary>
            public const string E0145 = "E0145";
            /// <summary>
            /// [INPUTパラメータ]支給年月が存在しない年月で設定されています。
            /// </summary>
            public const string E0146 = "E0146";
            /// <summary>
            /// 移動先の会社コードが[会社コード]に見つかりません。
            /// </summary>
            public const string E0147 = "E0147";
            /// <summary>
            /// 移動先の会社コードのセキュリティエラーです。
            /// </summary>
            public const string E0148 = "E0148";
            /// <summary>
            /// 出庫ファイルの保存に失敗しました。
            /// </summary>
            public const string E0149 = "E0149";
            /// <summary>
            /// [購買オーダ受入TKIF]の登録でエラーが発生しました。
            /// </summary>
            public const string E0150 = "E0150";
            /// <summary>
            /// HHTデバイスが見つかりませんでした。
            /// </summary>
            public const string E0151 = "E0151";
            /// <summary>
            /// 出庫処理でエラーが発生しました。
            /// </summary>
            public const string E0152 = "E0152";
            /// <summary>
            /// 原価繰越で翌期原価（FTR）が利用できません。
            /// </summary>
            public const string E0153 = "E0153";
            /// <summary>
            /// ファイル転送処理でディレクトリ操作が失敗しました。$CR$ディレクトリがアクセスされている可能性があります。
            /// </summary>
            public const string E0154 = "E0154";
            /// <summary>
            /// [原価品目]のFTRデータ削除に失敗しました。翌期単価準備処理を中止します。
            /// </summary>
            public const string E0155 = "E0155";
            /// <summary>
            /// [原価品目詳細]のFTRデータ削除に失敗しました。翌期単価準備処理を中止します。
            /// </summary>
            public const string E0156 = "E0156";
            /// <summary>
            /// [棚卸管理]の追加に失敗しました。
            /// </summary>
            public const string E0159 = "E0159";
            /// <summary>
            /// 棚卸関連テーブルの内容が想定外の異常な状態です。管理者に連絡してください。
            /// </summary>
            public const string E0160 = "E0160";
            /// <summary>
            /// 棚卸実施単位が[棚卸実施単位マスタ]が見つかりません。
            /// </summary>
            public const string E0161 = "E0161";
            /// <summary>
            /// 循環棚卸IDが[棚卸管理]に見つかりません。
            /// </summary>
            public const string E0162 = "E0162";
            /// <summary>
            /// マスタLOC, ロケーション、棚卸実施単位の組合せが[LOC棚卸実施単位紐付マスタ]が見つかりません。
            /// </summary>
            public const string E0163 = "E0163";
            /// <summary>
            /// [繰返計画保守明細TK I/F]計画元予算単位が[MRPサイクル]に見つかりません。
            /// </summary>
            public const string E0164 = "E0164";
            /// <summary>
            /// 生産計画日の年の稼働日カレンダーが設定されていません。
            /// </summary>
            public const string E0165 = "E0165";
            /// <summary>
            /// 指定された稼働日WCは既に[MRPサイクル]に存在します。
            /// </summary>
            public const string E0166 = "E0166";
            /// <summary>
            /// 支払条件が設定されていません。設定してください。
            /// </summary>
            public const string E0167 = "E0167";
            /// <summary>
            /// 原材料在庫一覧表データ作成処理に失敗しました。
            /// </summary>
            public const string E0168 = "E0168";
            /// <summary>
            /// 単価調整更新処理に失敗しました。
            /// </summary>
            public const string E0169 = "E0169";
            /// <summary>
            /// 依頼番号の採番に失敗しました。
            /// </summary>
            public const string E0170 = "E0170";
            /// <summary>
            /// 保全品発注承認処理でエラーが発生しました。
            /// </summary>
            public const string E0171 = "E0171";
            /// <summary>
            /// 予算単位が存在しないか、またはマスタLOCが見つかりません。
            /// </summary>
            public const string E0173 = "E0173";
            /// <summary>
            /// フェリカが使用できません。$CR$フェリカをPCに差し込んだ上でアプリケーションを起動し直して下さい。$CR$（ドライバーのインストールも必要です。）
            /// </summary>
            public const string E0174 = "E0174";
            /// <summary>
            /// 日報ヘッダ[C_E201D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0176 = "E0176";
            /// <summary>
            /// 日報承認[C_E202D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0177 = "E0177";
            /// <summary>
            /// 設備稼働実績[C_E203D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0178 = "E0178";
            /// <summary>
            /// 勤務時間実績[C_E204D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0179 = "E0179";
            /// <summary>
            /// 生産実績[C_E205D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0180 = "E0180";
            /// <summary>
            /// 不良・ロス実績[C_E206D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0181 = "E0181";
            /// <summary>
            /// 生産計画[C_E207D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0182 = "E0182";
            /// <summary>
            /// [INPUTパラメータ]の更新でエラーが発生しました。
            /// </summary>
            public const string E0183 = "E0183";
            /// <summary>
            /// 充放電工程別生産実績[C_E225D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0184 = "E0184";
            /// <summary>
            /// 作業日報出庫指示情報[C_U236D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0185 = "E0185";
            /// <summary>
            /// 生産実績材料[C_E221D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0186 = "E0186";
            /// <summary>
            /// 不良ロス実績材料[C_E227D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0187 = "E0187";
            /// <summary>
            /// peve入出庫履歴[C_C206D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0188 = "E0188";
            /// <summary>
            /// 仕掛品収支[C_E216D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0189 = "E0189";
            /// <summary>
            /// 理論在庫[C_E215D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0190 = "E0190";
            /// <summary>
            /// 理論在庫詳細[C_E228D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0191 = "E0191";
            /// <summary>
            /// 工程別材料品番表示順[C_E229D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0192 = "E0192";
            /// <summary>
            /// 材料収支[C_E217D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0193 = "E0193";
            /// <summary>
            /// {0}が設定されていません。
            /// </summary>
            public const string E0194 = "E0194";
            /// <summary>
            /// 原価連携仕掛品収支[C_E218D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0195 = "E0195";
            /// <summary>
            /// 原価連携材料収支[C_E219D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0196 = "E0196";
            /// <summary>
            /// 出庫指示情報[C_E226D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0197 = "E0197";
            /// <summary>
            /// 仕入先変換マスタ[C_W102D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0198 = "E0198";
            /// <summary>
            /// 会計連携仕訳情報[C_W501D]の登録でエラーが発生しました。
            /// </summary>
            public const string E0199 = "E0199";
            /// <summary>
            /// 材料収支データが存在しません。
            /// </summary>
            public const string E0200 = "E0200";
            /// <summary>
            /// peve受入履歴[C_C205D]の更新でエラーが発生しました。
            /// </summary>
            public const string E0201 = "E0201";
            /// <summary>
            /// peve入出庫履歴[C_C205D]の更新でエラーが発生しました。
            /// </summary>
            public const string E0202 = "E0202";
            /// <summary>
            /// ヘッダー情報と既存データに差異があります。調達費内訳アップロードを中止します。
            /// </summary>
            public const string E0203 = "E0203";
            /// <summary>
            /// 仕入先が存在しません。
            /// </summary>
            public const string E0204 = "E0204";
            /// <summary>
            /// 品番が存在しません。
            /// </summary>
            public const string E0205 = "E0205";
            /// <summary>
            /// 品種パターンが存在しません。
            /// </summary>
            public const string E0206 = "E0206";
            /// <summary>
            /// 数値のみ可能です。
            /// </summary>
            public const string E0207 = "E0207";
            /// <summary>
            /// 品番と仕入先の関連性が不正です。
            /// </summary>
            public const string E0208 = "E0208";
            /// <summary>
            /// 日報ヘッダ[C_E201D]の連携フラグの更新でエラーが発生しました。
            /// </summary>
            public const string E0209 = "E0209";
            /// <summary>
            /// 業務年月の取得でエラーが発生しました。
            /// </summary>
            public const string E0210 = "E0210";
            /// <summary>
            /// 収支表データ（材料）の作成に失敗しました。システム管理者に問い合わせてください
            /// </summary>
            public const string E0211 = "E0211";
            /// <summary>
            /// 収支表データ（仕掛品）の作成に失敗しました。システム管理者に問い合わせてください
            /// </summary>
            public const string E0212 = "E0212";
            /// <summary>
            /// 年月(終了)には、年月(開始)以降の年月を入力してください。
            /// </summary>
            public const string E0213 = "E0213";
            /// <summary>
            /// 予約残数が不足しています。
            /// </summary>
            public const string E0218 = "E0218";
            /// <summary>
            /// 相場変動見合分の合計単価が間違っています。調達費内訳CSVを再作成してください。
            /// </summary>
            public const string E0219 = "E0219";
            /// <summary>
            /// 調達努力可能分の合計単価が間違っています。調達費内訳CSVを再作成してください。
            /// </summary>
            public const string E0220 = "E0220";
            /// <summary>
            /// 単価内訳（合計）の合計単価が間違っています。調達費内訳CSVを再作成してください。
            /// </summary>
            public const string E0221 = "E0221";
            /// <summary>
            /// ［INPUTパラメタ］の相場変動見合分と調達努力可能分の合計単価が間違っています。調達費内訳CSVを再作成してください。
            /// </summary>
            public const string E0222 = "E0222";
            /// <summary>
            /// 調達費内訳基礎情報更新処理に失敗しました。
            /// </summary>
            public const string E0223 = "E0223";
            /// <summary>
            /// 経費計上で、AGC2（間接材料費）、AGC5（修繕費）以外が登録されています。
            /// </summary>
            public const string E0224 = "E0224";
            /// <summary>
            /// 汎用マスタ[C_X107D]が登録されていません。
            /// </summary>
            public const string E0225 = "E0225";
            /// <summary>
            /// 会計連携仕訳情報[C_W501D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0226 = "E0226";
            /// <summary>
            /// 区分明細マスタ[C_A120D]が登録されていません。
            /// </summary>
            public const string E0227 = "E0227";
            /// <summary>
            /// 品番が[標準原価積上情報]に見つかりません。
            /// </summary>
            public const string E0228 = "E0228";
            /// <summary>
            /// 原価連携材料収支[C_E219D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0229 = "E0229";
            /// <summary>
            /// peve入出庫履歴[C_C206D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0230 = "E0230";
            /// <summary>
            /// 出庫指示情報[C_E226D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0231 = "E0231";
            /// <summary>
            /// 予約数、スポット数が不足しています。
            /// </summary>
            public const string E0232 = "E0232";
            /// <summary>
            /// トヨタ協定単価情報更新処理に失敗しました。
            /// </summary>
            public const string E0233 = "E0233";
            /// <summary>
            /// 原価連携仕掛品収支[C_E218D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0234 = "E0234";
            /// <summary>
            /// 生産実績材料[C_E221D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0235 = "E0235";
            /// <summary>
            /// 不良ロス実績材料[C_E227D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0236 = "E0236";
            /// <summary>
            /// 理論在庫[C_E215D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0237 = "E0237";
            /// <summary>
            /// 理論在庫詳細[C_E228D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0238 = "E0238";
            /// <summary>
            /// 仕掛品収支[C_E216D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0239 = "E0239";
            /// <summary>
            /// 材料収支[C_E217D]の削除でエラーが発生しました。
            /// </summary>
            public const string E0240 = "E0240";
            /// <summary>
            /// 会計連携仕訳情報[C_W501D]の入力番号取得でエラーが発生しました。
            /// </summary>
            public const string E0241 = "E0241";
            /// <summary>
            /// 調達費内訳アップロードファイルの項目数が正しくありません。
            /// </summary>
            public const string E0242 = "E0242";
            /// <summary>
            /// 原価連携材料収支[C_E219D]の更新でエラーが発生しました。
            /// </summary>
            public const string E0243 = "E0243";
            /// <summary>
            /// 原価連携仕掛品収支[C_E218D]の更新でエラーが発生しました。
            /// </summary>
            public const string E0244 = "E0244";
            /// <summary>
            /// 発注依頼データ[C_C218D]から購買オーダ追加、変更TK IF[C_V603D]への変換でエラーが発生しました。
            /// </summary>
            public const string E0245 = "E0245";
            /// <summary>
            /// 単価情報が既に登録済みです。調達費内訳アップロードを中止します。
            /// </summary>
            public const string E0246 = "E0246";
            /// <summary>
            /// {0}に存在する{0}を入力してください。
            /// </summary>
            public const string E0247 = "E0247";
            /// <summary>
            /// ワークテーブルの削除でエラーが発生しました。
            /// </summary>
            public const string E0248 = "E0248";
            /// <summary>
            /// 発注依頼データ変換IF[C_C218D]の更新でエラーが発生しました。
            /// </summary>
            public const string E0250 = "E0250";
            /// <summary>
            /// 見積回答ファイルの項目数が正しくありません。
            /// </summary>
            public const string E0251 = "E0251";
            /// <summary>
            /// 見積依頼情報が未登録です。[見積依頼]に登録されている見積回答ファイルを選択してください。
            /// </summary>
            public const string E0252 = "E0252";
            /// <summary>
            /// Excel出力「内示差異一覧」でエラーが発生しました。$CR$システム管理者に問い合わせてください。
            /// </summary>
            public const string E0253 = "E0253";
            /// <summary>
            /// Excel出力「補給内示差異一覧」でエラーが発生しました。$CR$システム管理者に問い合わせてください。
            /// </summary>
            public const string E0254 = "E0254";
            /// <summary>
            /// Excel出力「納入計画差異一覧」でエラーが発生しました。$CR$システム管理者に問い合わせてください。
            /// </summary>
            public const string E0255 = "E0255";
            /// <summary>
            /// 作業日報の反映が完了していない為、承認できません。$CR$しばらく時間をおいてから実行してください。
            /// </summary>
            public const string E0259 = "E0259";
            /// <summary>
            /// 経理用収支の作成に失敗しました。システム管理者に問い合わせてください。
            /// </summary>
            public const string E0262 = "E0262";
            /// <summary>
            /// 振替依頼情報I/F[C_C220D]の理由コードが処理対象外です。
            /// </summary>
            public const string E0266 = "E0266";
            /// <summary>
            /// 振替依頼情報I/F[C_C220D]の変換でエラーが発生しました。
            /// </summary>
            public const string E0267 = "E0267";
            /// <summary>
            /// {0}$CR$は、製造未承認「×」の為、承認解除できません。
            /// </summary>
            public const string E0288 = "E0288";
            /// <summary>
            /// 想定外のエラーが発生しました。管理者に連絡してください。
            /// </summary>
            public const string E0291 = "E0291";
            /// <summary>
            /// 「パレットNo」は棚(置き場)に存在しません。
            /// </summary>
            public const string E9001 = "E9001";
            /// <summary>
            /// 「移動先棚番号」は、利用禁止となっています。
            /// </summary>
            public const string E9002 = "E9002";
            /// <summary>
            /// 「移動先棚番号」は、現在は使用可能日ではありません。
            /// </summary>
            public const string E9003 = "E9003";
            /// <summary>
            /// 「判定日」は「注液日」よりも過去にする事はできません。
            /// </summary>
            public const string E9004 = "E9004";
            /// <summary>
            /// 「判定日」は「注液日」より１０日以上経過した日付で登録はできません。
            /// </summary>
            public const string E9005 = "E9005";
            /// <summary>
            /// 「スタック数」はゼロ以下にすることはできません。
            /// </summary>
            public const string E9006 = "E9006";
            /// <summary>
            /// 「パレットNo」は存在しません。
            /// </summary>
            public const string E9007 = "E9007";
            /// <summary>
            /// 「棚番号」は、利用禁止となっています。  
            /// </summary>
            public const string E9008 = "E9008";
            /// <summary>
            /// 「棚番号」は、現在は使用可能日ではありません。
            /// </summary>
            public const string E9009 = "E9009";
            /// <summary>
            /// 「棚番号」は、既に使用されています。
            /// </summary>
            public const string E9010 = "E9010";
            /// <summary>
            /// 「ライン」は存在しません。
            /// </summary>
            public const string E9011 = "E9011";
            /// <summary>
            /// 「工場」「場所」が登録されていません。登録して下さい。
            /// </summary>
            public const string E9012 = "E9012";
            /// <summary>
            /// システムの起動に必要な情報が不足しています。管理者へ連絡して下さい。
            /// </summary>
            public const string E9013 = "E9013";
            /// <summary>
            /// 「棚番号」は、現在は使用可能日ではありません。
            /// </summary>
            public const string E9014 = "E9014";
            /// <summary>
            /// 「入庫先場所」は、現在は使用可能日ではありません。
            /// </summary>
            public const string E9015 = "E9015";
            /// <summary>
            /// メニュー設定情報の登録に失敗しました。
            /// </summary>
            public const string E9016 = "E9016";
            /// <summary>
            /// ファイルの保存に失敗しました。
            /// </summary>
            public const string E9017 = "E9017";
            /// <summary>
            /// パレットNoは既に読み取られています。
            /// </summary>
            public const string E9018 = "E9018";
            /// <summary>
            /// 「入庫先場所」は、現在は使用可能日ではありません。
            /// </summary>
            public const string E9019 = "E9019";
            /// <summary>
            /// 現在利用可能な「入庫先」が見つかりません。管理者に連絡して下さい。
            /// </summary>
            public const string E9020 = "E9020";
            /// <summary>
            /// 入力された「棚番号」に対応する「棚名」取得に失敗しました。
            /// </summary>
            public const string E9021 = "E9021";
            /// <summary>
            /// パレット属性が設定されていません。
            /// </summary>
            public const string E9022 = "E9022";
            /// <summary>
            /// パレットと棚が一致しません。
            /// </summary>
            public const string E9023 = "E9023";
            /// <summary>
            /// システムエラーが発生しました。システム管理者に連絡して下さい。
            /// </summary>
            public const string E9024 = "E9024";
            /// <summary>
            /// 入出庫アラートリスト[C_T216D]の登録でエラーが発生しました。
            /// </summary>
            public const string E9026 = "E9026";
            /// <summary>
            /// 印刷処理に失敗しました。システム管理者に連絡してください。
            /// </summary>
            public const string E9030 = "E9030";
            /// <summary>
            /// ルート情報の取得に失敗しました。入出庫ルートヘッダマスタ[C_T113D] および 入出庫ルート明細マスタ[C_T114D]の設定を確認してください。
            /// </summary>
            public const string E9037 = "E9037";
            /// <summary>
            /// 出庫指示板登録[C_T219D]の登録でエラーが発生しました。
            /// </summary>
            public const string E9041 = "E9041";
            /// <summary>
            /// 代表車種スタックマスタ[C_T103D]に登録されていません。
            /// </summary>
            public const string E9055 = "E9055";
            /// <summary>
            /// パレット割当変更中にエラーが発生しました。
            /// </summary>
            public const string E9074 = "E9074";
            /// <summary>
            /// パレット割当解除中にエラーが発生しました。
            /// </summary>
            public const string E9075 = "E9075";
            /// <summary>
            /// 必須パラメタが設定されていません。
            /// </summary>
            public const string E9076 = "E9076";
            /// <summary>
            /// ルート情報が複数定義されています。入出庫ルート明細マスタ[C_T114D]の設定を確認してください。
            /// </summary>
            public const string E9077 = "E9077";
            /// <summary>
            /// 入庫先が入庫先割当で決定した棚番号と一致しません。
            /// </summary>
            public const string E9107 = "E9107";
            /// <summary>
            /// 入庫パレット登録中にエラーが発生しました。
            /// </summary>
            public const string E9108 = "E9108";
            /// <summary>
            /// 入庫登録中にエラーが発生しました。
            /// </summary>
            public const string E9109 = "E9109";
            /// <summary>
            /// パートナー倉庫入庫登録中エラーが発生しました。
            /// </summary>
            public const string E9110 = "E9110";
            /// <summary>
            /// 出庫登録中にエラーが発生しました。
            /// </summary>
            public const string E9111 = "E9111";
            /// <summary>
            /// パートナー倉庫出庫登録中エラーが発生しました。
            /// </summary>
            public const string E9112 = "E9112";
            /// <summary>
            /// 一次置き場またはDゾーンのロケーションではありません。
            /// </summary>
            public const string E9113 = "E9113";
            /// <summary>
            /// Dゾーン投入登録中にエラーが発生しました。
            /// </summary>
            public const string E9114 = "E9114";
            /// <summary>
            /// 選択したパレットはDゾーン投入できません。
            /// </summary>
            public const string E9115 = "E9115";
            /// <summary>
            /// 入庫先が入庫先割当で決定した場所と一致しません。
            /// </summary>
            public const string E9116 = "E9116";
            /// <summary>
            /// ユーザ情報が取得できません。
            /// </summary>
            public const string E9117 = "E9117";
            #endregion
        }

    }
}
