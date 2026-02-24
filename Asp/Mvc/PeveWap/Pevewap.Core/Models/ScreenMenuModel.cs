using System;
using System.Collections.Generic;

namespace Pevewap.Core.Models
{
    /// <summary>
    /// 画面メニューモデル
    /// </summary>
    public class ScreenMenuModel
    {

        #region クラス

        /// <summary>
        /// メニュー項目
        /// </summary>
        public class ScreenMenuItem
        {

            /// <summary>
            /// 画面ID
            /// </summary>
            public string ScreenId { get; set; }
            
            /// <summary>
            /// タイトル
            /// </summary>
            public string Title { get; set; }
            
            /// <summary>
            /// 権限
            /// </summary>
            public bool Permission { get; set; }

        }

        #endregion

        #region フィールド

        private Dictionary<String, ScreenMenuItem> menuMap;

        #endregion

        #region コンストラクタ

        /// <summary>
        /// コンストラクタ
        /// </summary>
        public ScreenMenuModel()
        {
            menuMap = new Dictionary<String, ScreenMenuItem>();
        }

        #endregion

        #region メソッド

        /// <summary>
        /// メニュー項目追加
        /// </summary>
        /// <param name="screenId"></param>
        /// <param name="title"></param>
        /// <param name="permission"></param>
        public void AddItem(string screenId, string title, bool permission)
        {
            var item = new ScreenMenuItem()
            {
                ScreenId = screenId,
                Title = title,
                Permission = permission
            };
            menuMap[screenId] = item;
        }

        /// <summary>
        /// メニュー項目取得
        /// </summary>
        /// <param name="id"></param>
        /// <returns></returns>
        public ScreenMenuItem GetItem(string id)
        {
            if (menuMap.ContainsKey(id))
                return menuMap[id];
            else
                return new ScreenMenuItem();
        }

        #endregion

    }
}