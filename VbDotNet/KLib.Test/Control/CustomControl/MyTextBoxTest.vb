Imports System.Text

Public Class MyTextBoxTest

    Private m_IME As New App.Ime     'IME

    Private Sub Form1_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) Handles MyBase.Load

        '▼MaxLength
        Me.txtDate.MaxLength = 8

        '▼許可する文字
        '数値
        Me.txtNum.PermitChars = New Char() {"0"c, "1"c, "2"c, "3"c, "4"c, "5"c, "6"c, "7"c, "8"c, "9"c}
        '半角カナカナ
        Me.txtHanKana.PermitChars = New Char() {"ｱ"c, "ｲ"c, "ｳ"c, "ｴ"c, "ｵ"c, "ｶ"c, "ｷ"c, "ｸ"c, "ｹ"c, "ｺ"c, "ｻ"c, "ｼ"c, "ｽ"c, "ｾ"c, "ｿ"c, "ﾀ"c, "ﾁ"c, "ﾂ"c, "ﾃ"c, "ﾄ"c, "ﾅ"c, "ﾆ"c, "ﾇ"c, "ﾈ"c, "ﾉ"c, "ﾊ"c, "ﾋ"c, "ﾌ"c, "ﾍ"c, "ﾎ"c, "ﾏ"c, "ﾐ"c, "ﾑ"c, "ﾒ"c, "ﾓ"c, "ﾔ"c, "ﾕ"c, "ﾖ"c, "ﾗ"c, "ﾘ"c, "ﾙ"c, "ﾚ"c, "ﾛ"c, "ﾜ"c, "ｦ"c, "ﾝ"c}

        '▼IMEの制御
        m_IME = New App.Ime()
        m_IME.Start()

        '全角ひらがな
        AddHandler Me.txtAll.GotFocus, AddressOf m_IME.txtHiraganaZen_GotFocus

        '半角カタカナ
        AddHandler Me.txtHanKana.GotFocus, AddressOf m_IME.txtFurigana_GotFocus

        '数字・アルファベット
        AddHandler Me.txtNum.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus
        AddHandler Me.txtDate.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus

    End Sub


End Class
