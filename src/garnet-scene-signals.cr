require "garnet-scene"
require "garnet-signals"

class Garnet::Scene
  abstract class BindingBase
    abstract def close : Nil

    # Older name for `#close`.
    @[Deprecated("Use `#close`")]
    def dispose : Nil
      close
    end
  end

  class Binding(T, C) < BindingBase
    getter? closed = false
    @watch : Signals::Watch(T)

    def initialize(@entity : Garnet::Entity, @source : Signals::Readable(T),
                   @changed : ->, &@component : T -> C)
      apply(@source.get)
      @watch = Signals.watch(@source) { |value, _previous| apply(value) }
    end

    # Stops applying *source* changes to the entity.
    def close : Nil
      return if @closed
      @closed = true
      @watch.close
    end

    # Older name for `#closed?`.
    @[Deprecated("Use `#closed?`")]
    def disposed? : Bool
      @closed
    end

    private def apply(value : T) : Nil
      return if @closed
      @entity << @component.call(value)
      @changed.call
    end
  end

  # Owns signal/component bindings and publishes immutable scene drawings.
  class Reactive
    getter drawing : Signals::Readable(Graphics::Drawing)

    @bindings = [] of BindingBase
    @revision : Signals::State(UInt64) = Signals::State.new(0_u64)
    @disposed = false

    def initialize(@scene : Garnet::Scene, @root : Garnet::Entity, &@on_extract : ->)
      @drawing = Signals::Computed.new do
        @revision.get
        @on_extract.call
        @scene.extract(@root)
      end
    end

    def initialize(@scene : Garnet::Scene, @root : Garnet::Entity)
      initialize(@scene, @root) { }
    end

    # Maps the current value of *source* to a component on *entity* immediately.
    #
    # Future changes replace that component and invalidate the drawing. Close
    # the returned binding to stop just this mapping, or close the reactive scene.
    # Raises `Scene::Error` after the reactive scene is closed.
    def bind(entity : Garnet::Entity, source : Signals::Readable(T), &component : T -> C) : Binding(T, C) forall T, C
      raise Scene::Error.new("Reactive scene is closed") if @disposed
      binding = Binding(T, C).new(entity, source, -> { invalidate }, &component)
      @bindings << binding
      binding
    end

    # Marks the drawing for extraction on its next read after an external scene edit.
    def invalidate : Nil
      return if @disposed
      @revision.update { |revision| revision &+ 1 }
    end

    # Stops every binding. Repeated calls have no effect.
    def close : Nil
      return if @disposed
      @disposed = true
      @bindings.each(&.close)
      @bindings.clear
    end

    # Older name for `#close`.
    @[Deprecated("Use `#close`")]
    def dispose : Nil
      close
    end

    # Reports whether `#close` has run.
    def closed? : Bool
      @disposed
    end

    # Older name for `#closed?`.
    @[Deprecated("Use `#closed?`")]
    def disposed? : Bool
      @disposed
    end
  end
end
