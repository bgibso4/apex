// CommonJS stand-in for expo/virtual/env (ESM-only), which babel-preset-expo
// substitutes for process.env.EXPO_PUBLIC_* outside Metro. Node-env Jest
// projects don't transform node_modules, so they map to this instead.
exports.env = process.env;
