Namespace KConst

    Public Class Message

        Public Class InputError
            Public Const MSG001 As String = "必須入力です"
            Public Const MSG002 As String = "半角数字のみで入力してください"
            Public Const MSG003 As String = "数字のみで入力してください"
            Public Const MSG004 As String = "半角アルファベットのみで入力してください"
            Public Const MSG005 As String = "半角数字と半角アルファベットのみで入力してください"
            Public Const MSG006 As String = "規定文字列のみで入力してください"
            Public Const MSG007 As String = "半角数字と小数点のみで入力してください"
        End Class

        Public Class FormatError
            Public Const MSG001 As String = "日付はyyyy/MM/ddの形式で入力してください"
            Public Const MSG002 As String = "日時はyyyy/MM/dd hh:mm:ssの形式で入力してください"
            Public Const MSG003 As String = "郵便番号は999-9999の形式で入力してください"
        End Class

        Public Class InputErrorArg
            Public Const MSG001 As String = "{0}桁以内で入力してください"
            Public Const MSG002 As String = "{0}バイト以内で入力してください"
            Public Const MSG003 As String = "小数は{0}の桁内で入力してください"
        End Class

    End Class

End Namespace
