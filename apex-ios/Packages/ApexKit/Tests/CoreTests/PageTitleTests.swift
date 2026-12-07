import Core
import Foundation
import Testing

/// A link's title is the page's own (Ben's pick, 2026-12-07, issue 383): its `og:title`, else its `<title>`, decoded
/// and trimmed. Apple's LinkPresentation gave a YouTube video its channel's name ("Me at the zoo" came back "jawed").
/// The fixtures are cut-down heads of the real pages, read with curl.
struct PageTitleTests {
    @Test func aYouTubePageGivesTheVideosTitleNotTheChannels() {
        let head = """
            <!DOCTYPE html><html lang="en"><head><title>Me at the zoo - YouTube</title>
            <meta name="title" content="Me at the zoo"><link rel="canonical" href="https://www.youtube.com/watch?v=jNQXAC9IVRw">
            <meta property="og:site_name" content="YouTube"><meta property="og:url" content="https://www.youtube.com/watch?v=jNQXAC9IVRw">
            <meta property="og:title" content="Me at the zoo"><meta property="og:image" content="https://i.ytimg.com/vi/jNQXAC9IVRw/hqdefault.jpg">
            <link itemprop="name" content="jawed"></head><body></body></html>
            """
        #expect(PageTitle.read(from: head) == "Me at the zoo")
    }

    @Test func aWikipediaHeadGivesItsOgTitle() {
        let head = """
            <!DOCTYPE html>
            <html class="client-nojs" lang="en" dir="ltr">
            <head>
            <meta charset="UTF-8">
            <title>Squat (exercise) - Wikipedia</title>
            <meta property="og:image" content="https://upload.wikimedia.org/wikipedia/commons/a/a1/Squats.svg">
            <meta property="og:title" content="Squat (exercise) - Wikipedia">
            <meta property="og:type" content="website">
            </head>
            """
        #expect(PageTitle.read(from: head) == "Squat (exercise) - Wikipedia")
    }

    @Test func aPageWithOnlyATitleGivesItTrimmedAndOnOneLine() {
        let head = """
            <html><head><meta charset="utf-8"><TITLE lang="en">
                Example
                Domain   </TITLE></head><body><h1>Example Domain</h1></body></html>
            """
        #expect(PageTitle.read(from: head) == "Example Domain")
    }

    @Test func entitiesAreDecoded() {
        let head = """
            <head><meta content='Rick Astley &#8211; Never Gonna Give You Up &amp; &quot;more&quot; &#x1F3B5; &lt;4K&gt; &apos;&#39;&nbsp;!' property='og:title'></head>
            """
        #expect(PageTitle.read(from: head) == "Rick Astley – Never Gonna Give You Up & \"more\" 🎵 <4K> '' !")
    }

    @Test func anUnknownEntityIsKeptAsWritten() {
        #expect(PageTitle.read(from: "<title>Fish &chips; &#xZZ; &</title>") == "Fish &chips; &#xZZ; &")
    }

    @Test func theOgTitleWinsWhereverItStandsInTheHead() {
        let head = #"<head><title>Site name</title><meta name="og:title" content="The article"></head>"#
        #expect(PageTitle.read(from: head) == "The article")
    }

    @Test func anEmptyOgTitleFallsBackToTheTitle() {
        let head = #"<head><meta property="og:title" content="   "><title>Kept</title></head>"#
        #expect(PageTitle.read(from: head) == "Kept")
    }

    @Test func aTitleInTheBodyIsNotThePages() {
        let page = #"<html><head><meta charset="utf-8"></head><body><svg><title>An icon</title></svg></body></html>"#
        #expect(PageTitle.read(from: page) == nil)
    }

    @Test func aPageWithNoTitleGivesNothing() {
        #expect(PageTitle.read(from: "<html><head></head><body>Hello</body></html>") == nil)
        #expect(PageTitle.read(from: "") == nil)
        #expect(PageTitle.read(from: "<title>  </title>") == nil)
    }

    @Test func otherOgPropertiesAreNotTheTitle() {
        let head =
            #"<head><meta property="og:title:alt" content="Wrong"><meta property="twitter:title" content="Wrong"></head>"#
        #expect(PageTitle.read(from: head) == nil)
    }

    @Test func aGreaterThanInsideAQuotedValueKeepsTheOgTitle() {
        let head = #"<head><meta property="og:title" content="Squat > Deadlift"><title>Other</title></head>"#
        #expect(PageTitle.read(from: head) == "Squat > Deadlift")
    }

    @Test func aBareValueIsRead() {
        #expect(PageTitle.read(from: "<head><meta property=og:title content=Squats></head>") == "Squats")
    }

    @Test func aHeadWithNoEndIsReadUpToTheBody() {
        let page = "<html><title>Kept</title><body><svg><title>Not this</title></svg>"
        #expect(PageTitle.read(from: page) == "Kept")
    }

    @Test func anOgTitleAfterTheHeadIsNotRead() {
        let page = #"<head><title>Head</title></head><body><meta property="og:title" content="Body"></body>"#
        #expect(PageTitle.read(from: page) == "Head")
    }

    @Test func nullsAndSurrogatesAreKeptAsWritten() {
        #expect(PageTitle.read(from: "<title>A&#0;B &#xD800;</title>") == "A&#0;B &#xD800;")
    }

    /// Old pages write Windows-1252's numbers for its punctuation: `&#150;` means an en dash.
    @Test func windowsPunctuationNumbersAreItsCharacters() {
        #expect(PageTitle.read(from: "<title>Lift &#150; &#147;hard&#148; &#133;</title>") == "Lift – “hard” …")
    }

    @Test func guillemetsAreDecoded() {
        #expect(PageTitle.read(from: "<title>Site &raquo; Page &laquo;</title>") == "Site » Page «")
    }

    // MARK: The page's bytes

    @Test func aUTF8PageIsRead() {
        #expect(PageTitle.read(fromPage: Data("<title>Café · Squat</title>".utf8)) == "Café · Squat")
    }

    /// A page cut at the fetch's limit can end inside a character: what came before it is still read as UTF-8.
    @Test func aPageCutInsideACharacterIsStillUTF8() {
        let page = Data("<title>Café</title><p>é".utf8).dropLast()
        #expect(PageTitle.read(fromPage: page) == "Café")
    }

    @Test func aLatin1PageIsRead() {
        // "<title>Caf", then é as Latin-1 writes it, which is not UTF-8.
        let page = Data("<title>Caf".utf8) + Data([0xE9]) + Data("</title>".utf8)
        #expect(PageTitle.read(fromPage: page) == "Café")
    }
}
