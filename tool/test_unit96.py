import unittest
import unit96


class Unit96ExtractionTest(unittest.TestCase):
    def test_specific_actions_before_screen_owner(self):
        for source in (
            "DeckPickerAnalyticsOptInDialogTest.kt",
            "anki/analytics/PreferencesAnalyticsTest.kt",
            "anki/logging/ActivityLaunchLoggerTest.kt",
        ):
            self.assertEqual(unit96.owner(source), "117")
        self.assertEqual(unit96.owner("PreviewerFragmentTest.kt"), "106")
        self.assertNotEqual(unit96.owner("AsyncDialogFragmentsTest.kt"), "101")
        self.assertEqual(unit96.owner("DeckPickerImportTest.kt"), "113")
        self.assertEqual(unit96.owner("DeckPickerLoginSyncStateTest.kt"), "101")
        self.assertEqual(unit96.owner("SyncMediaWorkerTest.kt"), "101")

    def test_multiline_kotlin_test_and_backtick_name_survive_comments_and_strings(self):
        src = """// @Test fun fake() { assertTrue(false) }\nclass C {\n @Test\n fun `handles multiline`() {\n   val s = "assertEquals(1, 2) // fake"\n   /* assertTrue(false) */\n   prepare(\n      value\n   )\n   clickButton()\n   assertEquals(1, actual)\n }\n}"""
        rows = unit96.extract("AnkiDroid/src/test/ReviewerTest.kt", src, "abc")
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0][2], "handles multiline")
        self.assertIn("prepare(", rows[0][4])
        self.assertIn("value", rows[0][4])
        self.assertIn("clickButton", rows[0][5])
        self.assertIn("assertEquals(1, actual)", rows[0][6])
        self.assertNotIn("fake", rows[0][6])

    def test_expression_body_retains_assertions(self):
        row = unit96.extract(
            "AnkiDroid/src/test/AlarmTest.kt",
            "@Test fun fires() = runTest { assertTrue(true) }",
            "sha",
        )[0]
        self.assertEqual(row[2], "fires")
        self.assertIn("expression body", row[7])
        self.assertIn("assertTrue", row[6])

    def test_helper_file_is_retained_as_explicit_unparsed_record(self):
        row = unit96.extract(
            "AnkiDroid/src/test/Helper.kt", "class Helper { fun build() = 1 }", "sha"
        )[0]
        self.assertIn("no test method", row[2])
        self.assertIn("manual review", row[7])

    def test_hooks_and_ignored(self):
        src = """@Before fun setup() {}
        @Ignore("flaky") @org.junit.Test public fun `it's a test`() { assertTrue(true) }
        @After fun teardown() {}"""
        rows = unit96.extract("ReviewerTest.kt", src, "sha")
        self.assertEqual(len(rows), 1)
        self.assertEqual(rows[0][2:4], ("it's a test", "105"))
        self.assertIn("setup", rows[0][4])
        self.assertIn("ignored", rows[0][7])
        self.assertEqual(rows[0][8], 2)

    def test_named_operations(self):
        src = """@Test fun review() {
        val card = createCard()
        answerCard(card)
        card.reps shouldBe 1
        shouldThrow<Exception> { fail() }
        }"""
        row = unit96.extract("SchedulerTest.kt", src, "sha")[0]
        self.assertIn("createCard", row[4])
        self.assertIn("answerCard", row[5])
        self.assertIn("shouldBe", row[6])
        self.assertIn("shouldThrow", row[6])

    def test_multiline_context_and_owner(self):
        src = """@Test fun columns() {
          customHelper()
          assertEquals(
            expected,
            actual
          )
        }"""
        row = unit96.extract("BrowserColumnCollectionTest.kt", src, "sha")[0]
        self.assertEqual(row[3], "107")
        self.assertIn("expected, actual", row[6])
        self.assertIn("customHelper()", row[9])
