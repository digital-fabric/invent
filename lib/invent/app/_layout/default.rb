export template { |**props|
  html {
    head {
      title "Invent!"
      meta charset: 'utf-8'
      meta name: 'viewport', content: 'width=device-width, initial-scale=1.0'

      link rel: 'preconnect', href: 'https://fonts.googleapis.com'
      link rel: 'preconnect', href: 'https://fonts.gstatic.com', crossorigin: true
      link href: 'https://fonts.googleapis.com/css2?family=Fira+Sans+Condensed:ital,wght@0,400;0,700;1,400&display=swap', rel: 'stylesheet'
      link href: 'https://fonts.googleapis.com/css2?family=Fira+Mono:wght@400;500;700&display=swap', rel: 'stylesheet'

      link rel: "stylesheet", type: "text/css", href: "/assets/style.css?v=2"
      link rel: "stylesheet", type: "text/css", href: "/assets/code-styling.css"

      script(type: 'module', src: "https://cdn.jsdelivr.net/gh/starfederation/datastar@v1.0.4/bundles/datastar.js")
    }
    body {
      main {
        render_children(**props)
      }
      auto_refresh!
    }
  }
}
