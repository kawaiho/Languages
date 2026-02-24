Imports System
Imports System.Collections.Generic
Imports System.Text
Imports System.Runtime.InteropServices

Namespace App

    ''' <summary>
    ''' IMEの制御を行う
    ''' </summary>
    ''' <remarks>コントロール毎にIMEの切り替えを行う</remarks>
    Public Class Ime

        '変換
        Public Enum conversion
            Alphanumeric = &H0
            Native = &H1
            Katakana = &H2
            Language = &H3
            Fullshape = &H8
            Roman = &H10
            Charcode = &H20
            HanjaConvert = &H40
            SoftKbd = &H80
            NoConversion = &H100
            Eudc = &H200
            Symbol = &H400
            Fixed = &H800
            HiraganaZen = Native Or Roman Or Fullshape
            KatakanaZen = Native Or Roman Or Katakana Or Fullshape
            KatakanaHan = Native Or Roman Or Katakana Or Language
            AlphanumericZen = Roman Or Fullshape
            AlphanumericHan = Roman
        End Enum

        '文
        Public Enum Sentence
            None = &H0 '直接入力
            PluralClause = &H1 '複数の節
            SingleConvert = &H2
            Automatic = &H4
            PhrasePredict = &H8 '言い回しを予言
            Conversation = &H10 '対話
        End Enum

        <DllImport("Imm32.dll")> _
        Protected Shared Function ImmGetContext(ByVal hwnd As IntPtr) As IntPtr
        End Function

        <DllImport("Imm32.dll")> _
        Protected Shared Function ImmReleaseContext(ByVal hwnd As IntPtr, ByVal himc As IntPtr) As Boolean
        End Function

        <DllImport("Imm32.dll")> _
        Protected Shared Function ImmSetConversionStatus(ByVal himc As IntPtr, ByVal fdwConversion As System.UInt32, ByVal fdwSentence As System.UInt32) As Boolean
        End Function

        <DllImport("Imm32.dll")> _
        Protected Shared Function ImmGetOpenStatus(ByVal hwnd As IntPtr) As Boolean
        End Function

        <DllImport("Imm32.dll")> _
        Protected Shared Function ImmSetOpenStatus(ByVal hwnd As IntPtr, ByVal fOpen As Boolean) As Boolean
        End Function

        Private _hwnd As New IntPtr(0)

        Public Property HWnd() As IntPtr
            Get
                Return Me._hwnd
            End Get
            Set(ByVal value As IntPtr)
                Me._hwnd = value
            End Set
        End Property

        Public Sub New()
        End Sub

        Public Sub New(ByVal hwnd As IntPtr)
            Me._hwnd = hwnd
        End Sub

        Public Sub Start()
            Dim himc As IntPtr = ImmGetContext(Me._hwnd)
            ImmSetOpenStatus(himc, True)
            ImmReleaseContext(Me._hwnd, himc)
        End Sub

        Public Sub SetMode(ByVal conversion As conversion, ByVal sentence As Sentence)

            Dim himc As IntPtr = ImmGetContext(Me._hwnd)

            If Not ImmGetOpenStatus(himc) Then
                ImmSetOpenStatus(himc, True)
            End If

            ImmSetConversionStatus(himc, CType(conversion, System.UInt32), CType(sentence, System.UInt32))
            ImmReleaseContext(Me._hwnd, himc)

        End Sub

        ''' <summary>
        ''' IMEを全角ひらがなにする
        ''' </summary>
        Public Sub txtHiraganaZen_GotFocus(ByVal sender As Object, ByVal e As EventArgs)

            Me.HWnd = CType(sender, TextBox).Handle
            Me.SetMode(App.Ime.conversion.HiraganaZen, App.Ime.Sentence.PhrasePredict)

        End Sub

        ''' <summary>
        ''' IMEを半角カタカナにする
        ''' </summary>
        Public Sub txtFurigana_GotFocus(ByVal sender As Object, ByVal e As EventArgs)

            Me.HWnd = CType(sender, TextBox).Handle
            Me.SetMode(App.Ime.conversion.KatakanaHan, App.Ime.Sentence.None)

        End Sub

        ''' <summary>
        ''' IMEを数字・アルファベットにする
        ''' </summary>
        Public Sub txtAlphanumeric_GotFocus(ByVal sender As Object, ByVal e As EventArgs)

            Me.HWnd = CType(sender, TextBox).Handle
            Me.SetMode(App.Ime.conversion.Alphanumeric, App.Ime.Sentence.None)

        End Sub

    End Class

End Namespace
