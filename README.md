# Garnet Scene Signals

`garnet-scene-signals` binds typed signals to ordinary ECS components and
publishes lazy immutable scene drawings. It is optional: `garnet-scene` does
not depend on signals, and bound entities contain the same components used by
nonreactive game code.

```crystal
require "garnet-scene-signals"

x = Garnet::Signals::State.new(0_f32)
reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, root)

reactive.bind(player, x) do |value|
  Garnet::Scene::Components::Transform.new(x: value)
end

drawing = reactive.drawing # Signals::Readable(Graphics::Drawing)
```

Each binding writes its initial value immediately, watches subsequent semantic
changes, and invalidates one lazy scene extraction. Batched signal changes can
update many components without exposing an intermediate drawing. Keep the
`Reactive` owner alive for as long as the bindings are wanted and call
`close` to disconnect them deterministically (`closed?` reports it). The older
`dispose`/`disposed?` names remain as deprecated aliases. Binding through a
closed `Reactive` raises `Scene::Error`, a `Garnet::Error`.

Call `invalidate` after structural edits such as adding, removing, or
reparenting entities. Structural mutation is not hidden or intercepted by this
adapter. `garnet-graphics-signals` can render `reactive.drawing` directly and
retain its GPU output while its revision is unchanged.

