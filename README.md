# Invent - Live Programming for Ruby

Invent is a Ruby gem for live interactive programming, intended as an
alternative to the familiar IRB REPL, and Interactive programming for Ruby.
Invent takes Ruby files and renders them as you edit them, providing you with
instant feedback as you explore your code and try stuff out.

## Why Invent?

When you have an idea for some piece of software you want to build, and you want
to try stuff out, the classic tool for that is IRB. IRB is a REPL that lets you enter little snippets of Ruby, and try them out. While IRB has greatly improved in the last few years, especially with regards to editing Ruby code in the REPL, it's still a substantially inferior experience compared to any modern editor.

In addition, with IRB it's not that easy to take code you entered and turn it
into an actual source file. You'll need to walk through the IRB history and
manually copy the code you're interested in.

Finally, when you exit IRB, your programming session is gone. While you could recall all the code you entered by recalling the history entries, any state you created is gone and needs to be rebuilt.

Invent provides an alternative for IRB by rendering your files to HTML,
executing each section of code and displaying the computation result below the code. Top-level comments are rendered as Markdown. Custom viewers allow rendering data in a variety of ways (for example, as a table or a chart). You can also define your own custom viewers.

With Invent, you can edit your source files in your favorite editor, and
immediately get feedback for your code whenever you save the file.

## Getting Started

Note: to run Invent, you'll need a Linux machine with a recent kernel (at least
6.17), and a recent version of Ruby (at least 4.0). To install invent, run the
following:

```bash
gem install invent
```

To start invent, switch to the directory containing the source files you want to
work on, and run the following:

```bash
cd my-files
invent .
```

Otherwise, you can pass the target directory as an argument to `invent`:

```bash
invent my-files
```

# Roadmap

- Smart caching for sections: avoid re'evaluating code that hasn't changed,
  avoid rendering sections that have not changed
- More viewers: tables, charts
- CLI for rendering to static HTML files
- Tests!
