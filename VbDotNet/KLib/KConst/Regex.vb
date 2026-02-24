Namespace KConst

    Public Class Regex

        '半角数字
        Public Const NUMERIC_HALF As String = "^[0-9]+$"
        '半角小数
        Public Const DECIMAL_HALF As String = "^[0-9.]+$"
        '半角全角数字
        Public Const NUMERIC As String = "^[0-9０-９]+$"
        '日時 2011-01-01
        Public Const DATETIME As String = "^\d{2,4}[-/]\d{1,2}[-/]\d{1,2}\s([0-1][0-9]|[2][0-3]):[0-5][0-9]:[0-5][0-9]$"
        '日時 2011/01/01
        Public Const DATETIME_SLASH As String = "\d{2,4}/\d{1,2}/\d{1,2}\s([0-1][0-9]|[2][0-3]):[0-5][0-9]:[0-5][0-9]$"
        '半角アルファベット
        Public Const ALPHA_HALF As String = "^[a-zA-Z]+$"
        '半角数字アルファベット
        Public Const ALPHA_NUMERIC_HALF As String = "^[a-zA-Z0-9]+$"
        '郵便番号
        Public Const POST As String = "\d\d\d-\d\d\d\d"

    End Class

End Namespace
