require "./spec_helper"

alias SignalScenePlacement = Garnet::Scene::Components
alias SignalSceneDrawing = Garnet::Graphics::Components
alias SignalSceneGraphics = Garnet::Graphics

describe Garnet::Scene::Reactive do
  it "binds signals into ordinary components and publishes drawing revisions" do
    entity = Garnet::Entity.new
    entity << SignalSceneDrawing::MeshDrawable.new(
      SignalSceneGraphics::Drawing::QUAD,
      SignalSceneGraphics::Material.new(SignalSceneGraphics::TextureRegion.new(SignalSceneGraphics::Drawing.white))
    )
    x = Garnet::Signals::State.new(2_f32)
    reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, entity)
    reactive.bind(entity, x) { |value| SignalScenePlacement::Transform.new(x: value) }

    first = reactive.drawing.snapshot
    first.value[0].as(SignalSceneGraphics::PrimitiveOp).transform.transform(0_f32, 0_f32)[0].should eq(2_f32)

    x.set(9_f32)
    second = reactive.drawing.snapshot
    second.revision.should be > first.revision
    second.value[0].as(SignalSceneGraphics::PrimitiveOp).transform.transform(0_f32, 0_f32)[0].should eq(9_f32)
  end

  it "coalesces multiple bindings into one lazy extraction" do
    entity = Garnet::Entity.new
    x = Garnet::Signals::State.new(0_f32)
    opacity = Garnet::Signals::State.new(1_f32)
    extractions = 0
    reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, entity) { extractions += 1 }
    reactive.bind(entity, x) { |value| SignalScenePlacement::Transform.new(x: value) }
    reactive.bind(entity, opacity) { |value| SignalSceneDrawing::Layer.new(value) }
    reactive.drawing.get

    Garnet::Signals.batch do
      x.set(4_f32)
      opacity.set(0.5_f32)
    end

    extractions.should eq(1)
    reactive.drawing.get
    extractions.should eq(2)
  end

  it "supports explicit invalidation for structural scene edits" do
    root = Garnet::Entity.new
    reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, root)
    first = reactive.drawing.snapshot

    root << Garnet::Entity.new
    reactive.invalidate

    reactive.drawing.snapshot.revision.should be > first.revision
  end

  it "stops applying component changes after disposal" do
    entity = Garnet::Entity.new
    x = Garnet::Signals::State.new(1_f32)
    reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, entity)
    reactive.bind(entity, x) { |value| SignalScenePlacement::Transform.new(x: value) }
    reactive.close
    reactive.closed?.should be_true

    x.set(7_f32)

    entity[SignalScenePlacement::Transform].x.should eq(1_f32)
    expect_raises(Garnet::Scene::Error, "closed") do
      reactive.bind(entity, x) { |value| SignalScenePlacement::Transform.new(x: value) }
    end
    Garnet::Scene::Error.new.should be_a(Garnet::Error)
  end

  it "closes bindings idempotently and keeps dispose as an alias" do
    entity = Garnet::Entity.new
    x = Garnet::Signals::State.new(1_f32)
    reactive = Garnet::Scene::Reactive.new(Garnet::Scene.new, entity)
    binding = reactive.bind(entity, x) { |value| SignalScenePlacement::Transform.new(x: value) }
    binding.close
    binding.close
    binding.closed?.should be_true
    x.set(3_f32)
    entity[SignalScenePlacement::Transform].x.should eq(1_f32)

    reactive.dispose
    reactive.closed?.should be_true
  end
end
