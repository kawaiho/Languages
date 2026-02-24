using System.Collections.Generic;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// 画面ベースモデルバックアップクラス
    /// </summary>
    public class BackupHistoryModel : Stack<BackUpModel>
    {
 
        /// <summary>
        /// 履歴に対象画面IDを保管する。
        /// </summary>
        /// <param name="screenId"></param>
        /// <param name="model"></param>
        public void BackUp(string screenId, QueryModel model)
        {
            //履歴の末尾が同一画面IDの場合、削除する。
            if (this.IsLastBackup(screenId)) this.Pop();
            //履歴に追加
            this.Push(new BackUpModel() { Model = model, ScreenId = screenId });
        }

        /// <summary>
        /// 履歴から対象画面IDを復元する。
        /// </summary>
        /// <param name="screenId"></param>
        /// <returns></returns>
        public QueryModel Recovery(string screenId)
        {
            //履歴の末尾が同一画面IDの場合、取得する。
            if (this.IsLastBackup(screenId))
                return this.Peek().Model;
            else
                return null;
        }

        /// <summary>
        /// 指定の画面IDが末尾かどうか判定する
        /// </summary>
        /// <param name="screenId"></param>
        /// <returns>最終：True　/ 最終でない</returns>
        public bool IsLastBackup(string screenId)
        {
            return this.Count == 0 ? false : (this.Peek().ScreenId == screenId);
        }

        /// <summary>
        /// 履歴一覧を取得する（最後の自分を含めない）
        /// </summary>
        /// <param name="screenId"></param>
        /// <returns></returns>
        public List<BackUpModel> GetHistoryList(string screenId)
        {
            var list = new List<BackUpModel>(this.ToArray());
            if (IsLastBackup(screenId)) list.RemoveAt(0);
            //スタックなので逆順に変換してから返す。
            list.Reverse();
            return list;
        }

    }
}