Layout = import '/_layout/default'

node_template = ->(key, value, root = false) {
  if root#!no_summary
    ul {
      value.each { |k, v|
        li {
          render node_template, k, v
        }
      }
    }
  elsif value.is_a?(String)
    a(key, href: File.join('/files', value))
  else  
    details(open: true) {
      summary {
        value.is_a?(String) ?
        a(key, href: File.join('/files', value)) :
        span(key)
      }
      if value.is_a?(Hash)
        ul {
          value.each { |k, v|
            li {
              render node_template, k, v
            }
          }
        }
      end
    }
  end
}

template = Layout.apply { |tree:|
  Kernel.puts '*' * 40
  Kernel.pp tree
  Kernel.puts
  div(class: 'content') {
    render node_template, 'root', tree, true
  }

}

def get_directory_tree(dir, root = dir)
  p get_directory_tree: root, dir: dir
  Dir.children(dir).each_with_object({}) do |name, tree|
    path = File.join(dir, name)
    next if File.file?(path) && path !~ /\.rb$/

    tree[name] = File.directory?(path) ?
      get_directory_tree(path, root) : relative_path(path, root)
  end
end

def relative_path(path, root)
  path.gsub(root, '')
end

ROOT = @env[:invent_root]

export ->(req) {
  tree = get_directory_tree(ROOT)
  req.respond_html(Papercraft.html(template, tree:))
}
