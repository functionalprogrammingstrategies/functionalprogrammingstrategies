import scala.sys.process._
import sbt.nio._
import sbt.nio.file.FileTreeView
import sbt.nio.Keys._
import sbt.io.IO
import sbt.Keys.streams
import java.io.File

ThisBuild / organization := "com.scalawithcats"
ThisBuild / version := "0.0.1"

ThisBuild / scalaVersion := "3.10.1"

ThisBuild / useSuperShell := false
Global / onChangedBuildSource := ReloadOnSourceChanges
Global / logLevel := Level.Info

val catsVersion = "2.13.0"
val doodleVersion = "0.30.0"

libraryDependencies ++= Seq(
  "org.typelevel" %% "cats-core" % catsVersion,
  "org.creativescala" %% "doodle" % doodleVersion,
  "org.scalameta" %% "munit" % "0.7.29" % Test,
  "org.scalameta" %% "munit-scalacheck" % "0.7.29" % Test
)

mdocVariables := Map(
  "SCALA_VERSION" -> scalaVersion.value,
  "CATS_VERSION" -> catsVersion
)

def copyWithNewExtension(
    glob: Glob,
    src: File,
    dst: File,
    ext: String
): Seq[File] = {
  val sources =
    FileTreeView.default
      .list(glob)
      .collect { case (file, _) => file.toFile }
      .pair(Path.rebase(src, dst))
      .map { case (src, dst) =>
        src -> Path(
          s"${dst.getParent()}${File.separator}${dst.base}.${ext}"
        ).asFile
      }
  IO.copy(sources).toSeq
}

val pagesDirectory = settingKey[File](
  "The top of the directory tree that contains the book source."
)
pagesDirectory := sourceDirectory.value / "pages"

val pages =
  settingKey[Glob]("The source files for the book.")
pages := pagesDirectory.value.toGlob / ** / "*.typ"

val tempDirectory = settingKey[File](
  "The top of the directory tree into which md files are copied for formatting. Must be in the src directory so that scalafmt can find the files."
)
tempDirectory := (sourceDirectory.value / "main" / "scala" / "temp")

val formatTypst = taskKey[Seq[File]](
  "Format the typst files with scalafmt."
)
formatTypst := {
  streams.value.log.info("Formatting typst files")
  streams.value.log.info("Copying typst to temp directory")
  copyWithNewExtension(
    pages.value,
    pagesDirectory.value,
    tempDirectory.value,
    "md"
  )
  streams.value.log.info("Running scalafmt")
  scalafmtAll.value
  Seq.empty
}

val mdDirectory = settingKey[File](
  "The top of the directory tree into which md files are generated."
)
mdDirectory := (baseDirectory.value / "target" / "md")

val typstToMd =
  taskKey[Seq[File]]("Copy the typst files to md for mdoc.")
typstToMd := {
  streams.value.log.info("Copying typst files to md")
  copyWithNewExtension(
    pages.value,
    pagesDirectory.value,
    mdDirectory.value,
    "md"
  )
}

enablePlugins(MdocPlugin)
mdocIn := mdDirectory.value
mdocOut := target.value / "mdOut"

val typstDirectory = settingKey[File](
  "The top of the directory tree into which the mdoc processed typst files are generated."
)
typstDirectory := baseDirectory.value / "target" / "pages"

val mdToTypst = taskKey[Seq[File]](
  "Copy the mdoc processed md files to typst."
)
mdToTypst := {
  streams.value.log.info("Copying md files to typst")
  val glob = mdocOut.value.toGlob / ** / "*.md"
  copyWithNewExtension(
    glob,
    mdocOut.value,
    typstDirectory.value,
    "typ"
  )
}

val copyNonTypstFiles =
  taskKey[Seq[File]](
    "Copy non-md files to the typst build."
  )
copyNonTypstFiles := {
  streams.value.log.info("Copying non-md files to typst")
  val sources = FileTreeView.default
    .list(
      pagesDirectory.value.toGlob / ** / "*.{svg,png,bib,csl}"
    )
    .collect { case (file, _) => file.toFile }
    .pair(
      Path
        .rebase(pagesDirectory.value, typstDirectory.value)
    )
  IO.copy(sources).toSeq
}

val outputDirectory =
  settingKey[File]("Path where the built book goes.")
outputDirectory := baseDirectory.value / "dist"

val makeOutputDirectory =
  taskKey[Unit]("Make the output directory")
makeOutputDirectory := {
  val dir = outputDirectory.value
  s"mkdir -p $dir".!
}

val pdfFile = settingKey[File]("The PDF book file name.")
pdfFile := outputDirectory.value / "functional-programming-strategies.pdf"

val htmlFile = settingKey[File]("The HTML book file name.")
htmlFile := outputDirectory.value / "functional-programming-strategies.html"

val printPdfFile = settingKey[File]("The print edition PDF book file name.")
printPdfFile := outputDirectory.value / "functional-programming-strategies-print.pdf"

// Typst only uses the fonts bundled in the fonts directory, so the build
// doesn't depend on the fonts installed on the machine.
val typstFontOptions = settingKey[String]("Typst options to select fonts.")
typstFontOptions := s"--ignore-system-fonts --font-path ${baseDirectory.value / "fonts"}"

val typstPdf = taskKey[File]("Build the PDF using Typst")
typstPdf := {
  streams.value.log.info("Building PDF using typst")
  s"typst compile ${typstFontOptions.value} --format pdf ${typstDirectory.value}/fps.typ ${pdfFile.value}".!
  pdfFile.value
}

val typstPrintPdf =
  taskKey[File]("Build the print edition PDF, with mirrored margins, using Typst")
typstPrintPdf := {
  streams.value.log.info("Building print edition PDF using typst")
  s"typst compile ${typstFontOptions.value} --input edition=print --format pdf ${typstDirectory.value}/fps.typ ${printPdfFile.value}".!
  printPdfFile.value
}

val typstHtml = taskKey[File]("Build the HTML using Typst")
typstHtml := {
  streams.value.log.info("Building HTML using typst")
  s"typst compile ${typstFontOptions.value} --features html --format html ${typstDirectory.value}/fps.typ ${htmlFile.value}".!
  htmlFile.value
}

val typst = taskKey[File]("Build the book using Typst.")
typst := {
  typstHtml.value
  typstPdf.value
}

val buildPdf =
  taskKey[File](
    "Build the PDF, returning the path to the output."
  )
buildPdf / fileInputs += pages.value
buildPdf := Def
  .sequential(
    typstToMd,
    mdoc.toTask(""),
    mdToTypst,
    copyNonTypstFiles,
    makeOutputDirectory,
    typstPdf
  )
  .value

val build =
  taskKey[File](
    "Build the book, returning the path to the output."
  )
build / fileInputs += pages.value
build := Def
  .sequential(
    scalafmtAll,
    typstToMd,
    mdoc.toTask(""),
    mdToTypst,
    copyNonTypstFiles,
    makeOutputDirectory,
    typst
  )
  .value
