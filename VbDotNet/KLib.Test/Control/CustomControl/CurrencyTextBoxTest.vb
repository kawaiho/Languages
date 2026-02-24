Imports System.Text

Public Class CurrencyTextBoxTest

    Private m_IME As New App.Ime     'IME

    Private Sub Form1_Load(ByVal sender As System.Object, ByVal e As System.EventArgs) _
    Handles MyBase.Load

        'IMEの制御 数字・アルファベット
        m_IME = New App.Ime()
        m_IME.Start()

        AddHandler Me.CurrencyTextBox1.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus
        AddHandler Me.CurrencyTextBox2.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus
        AddHandler Me.CurrencyTextBox3.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus
        AddHandler Me.CurrencyTextBox4.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus
        AddHandler Me.CurrencyTextBox5.GotFocus, AddressOf m_IME.txtAlphanumeric_GotFocus

        '通貨用テキストボックスの設定
        Me.CurrencyTextBox2.DefaultZero = True

        Me.CurrencyTextBox3.IsMinus = True

        Me.CurrencyTextBox4.IsDecimalPoint = True

        Me.CurrencyTextBox5.IsMinus = True
        Me.CurrencyTextBox5.IsDecimalPoint = True
        'Me.CurrencyTextBox5.UsesDivideStyle = True

        Me.CurrencyTextBox6.IsMinus = True
        Me.CurrencyTextBox6.IsDecimalPoint = True
        Me.CurrencyTextBox6.ShowsMessage = False
        Me.CurrencyTextBox6.ClearsText = True

    End Sub

End Class
