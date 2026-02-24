Namespace App

    ''' <summary>
    ''' 自作の列挙型
    ''' </summary>
    ''' <remarks></remarks>
    Public Class EnumClass

        'データ登録
        Public Enum RegistResult
            success       '成功
            exceptionErr  '例外エラー
            unexpected    '想定外の（予想外の）
        End Enum

        '画面の処理区分
        Public Enum Process
            Insert      '挿入
            Update      '更新
            Delete      '削除
            Reference   '参照
        End Enum

        'マルチスレッドの処理状態
        Public Enum ThreadStatus
            NotStart    '開始していない
            Progressing '処理中
            Complete    '正常終了
            Cancel      'キャンセルされた
            Err         'エラー
        End Enum

    End Class

End Namespace
